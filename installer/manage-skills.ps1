<#
.SYNOPSIS
  Diagnostique, installe, met à jour, répare et désinstalle les skills et MCP utilisés par frontend-orchestrator.

.DESCRIPTION
  Compatible Windows PowerShell 5.1 et PowerShell 7+. Lance toujours les commandes claude / npx / npm / pip
  avec les droits de l'utilisateur courant. L'élévation UAC n'est demandée que pour installer des prérequis
  système (winget) : le script relance alors UNIQUEMENT -Action InstallSystemPrereqs en administrateur.

.EXAMPLE
  .\manage-skills.ps1 -Action Status
  .\manage-skills.ps1 -Action Install -Group core-orchestrator -DryRun
  .\manage-skills.ps1 -Action Install -Ids unslop,impeccable -AllowUnverified
  .\manage-skills.ps1 -Gui
#>
[CmdletBinding()]
param(
    [ValidateSet('Status', 'Install', 'Update', 'Uninstall', 'Repair', 'InstallSystemPrereqs')]
    [string]$Action = 'Status',
    [ValidateSet('all', 'core-orchestrator', 'anti-slop', 'code-copy', 'mcp')]
    [string]$Group = 'all',
    [string[]]$Ids = @(),
    [ValidateSet('user', 'project')]
    [string]$Scope = 'user',
    [string]$ProjectPath = (Get-Location).Path,
    [Alias('WhatIf')][switch]$DryRun,
    [switch]$Gui,
    [switch]$Yes,
    [switch]$AllowUnverified,
    [switch]$DeepCheck,
    [switch]$RemoveOrphanMarketplaces,
    [switch]$InstallSystemPrereqs,
    [string]$MissingTools = '',
    [string]$ManifestPath = '',
    [switch]$GuiSelfTest
)

$ErrorActionPreference = 'Stop'
# powershell -File transmet "a,b" comme une seule chaîne : on normalise la liste d'ids.
$Ids = @($Ids | ForEach-Object { $_ -split '[,; ]+' } | Where-Object { $_ })
$script:DryRunOn = [bool]$DryRun
$script:YesOn = [bool]$Yes
$script:AllowUnv = [bool]$AllowUnverified
$script:GuiMode = $false
$script:LogSink = $null
$script:ToolCache = @{}
$script:Summary = New-Object System.Collections.ArrayList
$script:HomeDir = $env:USERPROFILE
$script:ClaudeDir = Join-Path $env:USERPROFILE '.claude'
$script:ManifestFile = if ($ManifestPath) { $ManifestPath } else { Join-Path $PSScriptRoot 'dependencies.json' }
$script:StateCache = $null

# ----------------------------------------------------------------------------
# Journalisation
# ----------------------------------------------------------------------------
$script:LogDir = Join-Path $env:LOCALAPPDATA 'frontend-orchestrator\logs'
$script:LogFile = Join-Path $script:LogDir ('manage-skills-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date))
try { New-Item -ItemType Directory -Force -Path $script:LogDir | Out-Null } catch { }

function Write-Log {
    param([string]$Message, [string]$Level = 'INFO')
    $line = '{0:HH:mm:ss} [{1}] {2}' -f (Get-Date), $Level, $Message
    try { Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8 } catch { }
    if ($script:LogSink) { & $script:LogSink $line $Level; return }
    switch ($Level) {
        'ERROR' { Write-Host $line -ForegroundColor Red }
        'WARN' { Write-Host $line -ForegroundColor Yellow }
        'OK' { Write-Host $line -ForegroundColor Green }
        'DRY' { Write-Host $line -ForegroundColor Cyan }
        default { Write-Host $line }
    }
}

function Add-Summary([string]$Id, [string]$What, [string]$Result) {
    [void]$script:Summary.Add([pscustomobject]@{ Id = $Id; Action = $What; Résultat = $Result })
}

# ----------------------------------------------------------------------------
# Utilitaires
# ----------------------------------------------------------------------------
function Expand-Path([string]$p) {
    if ([string]::IsNullOrEmpty($p)) { return $p }
    if ($p.StartsWith('~')) { $p = Join-Path $env:USERPROFILE ($p.Substring(1).TrimStart('/', '\')) }
    return [Environment]::ExpandEnvironmentVariables($p)
}

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Read-JsonFile([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try { return (Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}

function Update-SessionPath {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:PATH = (@($m, $u) | Where-Object { $_ }) -join ';'
}

function Confirm-Action([string]$Message) {
    if ($script:DryRunOn) { return $true }
    if ($script:YesOn) { return $true }
    if ($script:GuiMode) {
        return ([System.Windows.Forms.MessageBox]::Show($Message, 'Confirmation', 'YesNo', 'Question') -eq 'Yes')
    }
    if (-not [Environment]::UserInteractive) { return $false }
    try { $r = Read-Host "$Message (o/N)" } catch { return $false }
    return ($r -match '^(o|oui|y|yes)$')
}

# ----------------------------------------------------------------------------
# Exécution de processus externes (sans cmd /c, arguments correctement cités)
# ----------------------------------------------------------------------------
function ConvertTo-ArgString([string[]]$ArgList) {
    $parts = foreach ($a in $ArgList) {
        if ($null -eq $a) { continue }
        if ($a -eq '' -or $a -match '[\s"]') {
            $s = $a -replace '(\\*)"', '$1$1\"'
            $s = $s -replace '(\\+)$', '$1$1'
            '"' + $s + '"'
        }
        else { $a }
    }
    return ($parts -join ' ')
}

function Invoke-Raw([string]$Path, [string[]]$ArgList, [string]$WorkDir, [int]$TimeoutSec = 900) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Path
    $psi.Arguments = ConvertTo-ArgString $ArgList
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardInput = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    if ($WorkDir -and (Test-Path -LiteralPath $WorkDir)) { $psi.WorkingDirectory = $WorkDir }
    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    try { [void]$p.Start() } catch { return [pscustomobject]@{ Code = -1; Output = $_.Exception.Message } }
    $p.StandardInput.Close()
    $o = $p.StandardOutput.ReadToEndAsync()
    $e = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutSec * 1000)) {
        try { $p.Kill() } catch { }
        return [pscustomobject]@{ Code = -2; Output = 'timeout' }
    }
    $p.WaitForExit()
    return [pscustomobject]@{ Code = $p.ExitCode; Output = (($o.Result + "`n" + $e.Result).Trim()) }
}

function Resolve-Python {
    if ($script:ToolCache.ContainsKey('__py')) { return $script:ToolCache['__py'] }
    $res = $null
    $cands = @(@('python', @()), @('python3', @()), @('py', @('-3')))
    foreach ($c in $cands) {
        $cmd = Get-Command $c[0] -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $cmd) { continue }
        $r = Invoke-Raw $cmd.Source (@($c[1]) + @('--version')) $null 30
        if ($r.Code -eq 0 -and $r.Output -match 'Python 3\.\d+') { $res = @{ Path = $cmd.Source; Pre = @($c[1]) }; break }
    }
    $script:ToolCache['__py'] = $res
    return $res
}

function Resolve-Exe([string]$Name) {
    $n = $Name
    if ($Name -match '^python3?$') { return (Resolve-Python) }
    if ($Name -match '^(npx|npm)$') { $n = "$Name.cmd" }
    $c = Get-Command $n -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return @{ Path = $c.Source; Pre = @() } }
    return $null
}

function Invoke-External {
    param([string]$Exe, [string[]]$ArgList, [string]$WorkDir, [switch]$ReadOnly, [switch]$Quiet)
    $display = ('{0} {1}' -f $Exe, ($ArgList -join ' ')).Trim()
    if ($script:DryRunOn -and -not $ReadOnly) {
        Write-Log "[DRY-RUN] $display" 'DRY'
        return [pscustomobject]@{ Ok = $true; Code = 0; Output = ''; Skipped = $false; Dry = $true }
    }
    $r = Resolve-Exe $Exe
    if (-not $r) {
        if (-not $Quiet) { Write-Log "Introuvable dans le PATH : $Exe" 'ERROR' }
        return [pscustomobject]@{ Ok = $false; Code = -1; Output = "introuvable : $Exe"; Skipped = $true; Dry = $false }
    }
    if (-not $Quiet) { Write-Log "> $display" }
    $o = Invoke-Raw $r.Path (@($r.Pre) + @($ArgList)) $WorkDir
    $ok = ($o.Code -eq 0)
    if (-not $Quiet -and $o.Output) {
        $lines = $o.Output -split "`r?`n" | Where-Object { $_ -ne '' } | Select-Object -First 25
        foreach ($l in $lines) { Write-Log ('    ' + $l) $(if ($ok) { 'INFO' } else { 'WARN' }) }
    }
    if (-not $ok -and -not $Quiet) { Write-Log "Code de sortie $($o.Code) : $display" 'ERROR' }
    return [pscustomobject]@{ Ok = $ok; Code = $o.Code; Output = $o.Output; Skipped = $false; Dry = $false }
}

# ----------------------------------------------------------------------------
# Détection des outils et prérequis
# ----------------------------------------------------------------------------
function Get-VersionOf([string]$Exe, [string[]]$ArgList, [string]$Rx) {
    $r = Resolve-Exe $Exe
    if (-not $r) { return $null }
    $o = Invoke-Raw $r.Path (@($r.Pre) + @($ArgList)) $null 30
    $ver = $null
    if ($o.Output -match $Rx) { try { $ver = [version]$Matches[1] } catch { $ver = $null } }
    return [pscustomobject]@{ Present = ($o.Code -eq 0); Version = $ver; Path = $r.Path }
}

function Get-Tool([string]$Name) {
    if ($script:ToolCache.ContainsKey($Name)) { return $script:ToolCache[$Name] }
    $info = [pscustomobject]@{ Name = $Name; Present = $false; Version = $null; Path = $null }
    $x = $null
    switch ($Name) {
        'node' { $x = Get-VersionOf 'node' @('--version') '(\d+\.\d+(?:\.\d+)?)' }
        'git' { $x = Get-VersionOf 'git' @('--version') '(\d+\.\d+\.\d+)' }
        'claude' { $x = Get-VersionOf 'claude' @('--version') '(\d+\.\d+\.\d+)' }
        'ffmpeg' { $x = Get-VersionOf 'ffmpeg' @('-version') 'version\s+(\d+\.\d+(?:\.\d+)?)' }
        'python' { $x = Get-VersionOf 'python' @('--version') 'Python\s+(\d+\.\d+(?:\.\d+)?)' }
        'chrome' {
            $paths = @(
                "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
                "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
                "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
                "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
                "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe")
            $hit = $paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
            if ($hit) { $x = [pscustomobject]@{ Present = $true; Version = $null; Path = $hit } }
        }
    }
    if ($x) { $info = [pscustomobject]@{ Name = $Name; Present = [bool]$x.Present; Version = $x.Version; Path = $x.Path } }
    $script:ToolCache[$Name] = $info
    return $info
}

function Test-Prereq([string]$Spec) {
    $res = [pscustomobject]@{ Spec = $Spec; Tool = $Spec; Ok = $true; Missing = $false; Reason = '' }
    if ($Spec -match '^(?<t>[a-z]+)(?<n>\d*)(?:>=(?<v>[\d\.]+))?$') {
        $tool = $Matches['t']; $min = $Matches['v']
        if ($tool -eq 'python' -and $Matches['n'] -eq '3' -and -not $min) { $min = '3.0' }
        if ($min -and $min -notmatch '\.') { $min = "$min.0" }
        $res.Tool = $tool
        $t = Get-Tool $tool
        if (-not $t.Present) { $res.Ok = $false; $res.Missing = $true; $res.Reason = "$tool absent" }
        elseif ($min -and $t.Version -and ([version]$min) -gt $t.Version) { $res.Ok = $false; $res.Reason = "$tool $($t.Version) < $min" }
    }
    return $res
}

function Get-FailedPrereqs($Dep) {
    $out = @()
    foreach ($s in @($Dep.prereqs)) {
        if (-not $s -or $s -like 'claude*') { continue }
        $r = Test-Prereq $s
        if (-not $r.Ok) { $out += $r }
    }
    return $out
}

function Install-SystemPrereqs {
    param([string[]]$Tools)
    Write-Log "Installation des prérequis système : $($Tools -join ', ')"
    foreach ($t in $Tools) {
        $spec = $script:Manifest.systemTools.$t
        if (-not $spec -or -not $spec.wingetId) { Write-Log "Pas d'identifiant winget pour '$t' : installation manuelle requise." 'WARN'; Add-Summary $t 'prérequis' 'manuel'; continue }
        $r = Invoke-External 'winget' @('install', '--id', $spec.wingetId, '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements')
        Add-Summary $t 'prérequis (winget)' $(if ($r.Ok) { 'OK' } else { 'Échec' })
    }
}

function Request-SystemPrereqs([string[]]$Tools) {
    if (-not $Tools -or $Tools.Count -eq 0) { return }
    if ($script:DryRunOn) { Write-Log "[DRY-RUN] Élévation UAC ciblée puis winget pour : $($Tools -join ', ')" 'DRY'; return }
    if (-not (Confirm-Action "Installer avec les droits administrateur (UAC) : $($Tools -join ', ') ?")) { Write-Log 'Prérequis système refusés.' 'WARN'; return }
    if (Test-IsAdmin) { Install-SystemPrereqs -Tools $Tools }
    else {
        $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $PSCommandPath), '-Action', 'InstallSystemPrereqs',
            '-InstallSystemPrereqs', '-MissingTools', ('"{0}"' -f ($Tools -join ',')), '-Yes', '-ManifestPath', ('"{0}"' -f $script:ManifestFile))
        Write-Log 'Relance élevée (UAC) limitée à InstallSystemPrereqs.'
        try { Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -ArgumentList $a }
        catch { Write-Log "Élévation refusée ou impossible : $($_.Exception.Message)" 'ERROR' }
    }
    Update-SessionPath
    $script:ToolCache.Clear()
}

# ----------------------------------------------------------------------------
# État des dépendances
# ----------------------------------------------------------------------------
function Reset-State { $script:StateCache = $null }

function Get-InstalledState {
    if ($script:StateCache) { return $script:StateCache }
    $plugins = @{}
    $claude = Get-Tool 'claude'
    if ($claude.Present) {
        $r = Invoke-External 'claude' @('plugin', 'list', '--json') -ReadOnly -Quiet
        if ($r.Ok -and $r.Output) {
            try {
                foreach ($it in @($r.Output | ConvertFrom-Json)) {
                    $id = $null
                    if ($it.PSObject.Properties['id']) { $id = [string]$it.id }
                    elseif ($it.PSObject.Properties['name'] -and $it.PSObject.Properties['marketplace']) { $id = "$($it.name)@$($it.marketplace)" }
                    elseif ($it.PSObject.Properties['name']) { $id = [string]$it.name }
                    if ($id) {
                        $en = $true
                        if ($it.PSObject.Properties['enabled']) { $en = [bool]$it.enabled }
                        $plugins[$id] = $en
                    }
                }
            } catch { }
        }
    }
    $ip = Read-JsonFile (Join-Path $script:ClaudeDir 'plugins\installed_plugins.json')
    if ($ip) {
        $src = if ($ip.PSObject.Properties['plugins']) { $ip.plugins } else { $ip }
        foreach ($p in $src.PSObject.Properties) { if (-not $plugins.ContainsKey($p.Name)) { $plugins[$p.Name] = $true } }
    }
    $settings = Read-JsonFile (Join-Path $script:ClaudeDir 'settings.json')
    if ($settings -and $settings.PSObject.Properties['enabledPlugins']) {
        foreach ($p in $settings.enabledPlugins.PSObject.Properties) {
            if ($p.Value -eq $false) { $plugins[$p.Name] = $false }
            elseif (-not $plugins.ContainsKey($p.Name)) { $plugins[$p.Name] = $true }
        }
    }
    $mkts = @()
    $km = Read-JsonFile (Join-Path $script:ClaudeDir 'plugins\known_marketplaces.json')
    if ($km) { $mkts = @($km.PSObject.Properties | ForEach-Object { $_.Name }) }
    $mcp = @()
    $cj = Read-JsonFile (Join-Path $script:HomeDir '.claude.json')
    if ($cj -and $cj.PSObject.Properties['mcpServers']) { $mcp += @($cj.mcpServers.PSObject.Properties | ForEach-Object { $_.Name }) }
    $pm = Read-JsonFile (Join-Path $ProjectPath '.mcp.json')
    if ($pm -and $pm.PSObject.Properties['mcpServers']) { $mcp += @($pm.mcpServers.PSObject.Properties | ForEach-Object { $_.Name }) }
    $pipHas = $false
    $py = Resolve-Python
    if ($py) { $pipHas = (Invoke-External 'python' @('-m', 'pip', 'show', 'desloppify') -ReadOnly -Quiet).Ok }
    $script:StateCache = [pscustomobject]@{ Plugins = $plugins; Marketplaces = $mkts; Mcp = @($mcp | Select-Object -Unique); PipDesloppify = $pipHas }
    return $script:StateCache
}

function Test-SkillPresent([string]$Name) {
    $paths = @((Join-Path $script:ClaudeDir "skills\$Name\SKILL.md"), (Join-Path $ProjectPath ".claude\skills\$Name\SKILL.md"))
    foreach ($p in $paths) { if (Test-Path -LiteralPath $p) { return $true } }
    return $false
}

function Get-DepState($Dep) {
    $st = Get-InstalledState
    $state = 'Absent'; $detail = ''
    $detect = @($Dep.detectSkills)
    if (-not $detect -or $detect.Count -eq 0 -or $detect[0] -eq $null) { $detect = @($Dep.skillNames) }
    $detect = @($detect | Where-Object { $_ })
    $present = @($detect | Where-Object { Test-SkillPresent $_ }).Count

    switch ($Dep.installMethod) {
        'plugin' {
            $key = "$($Dep.pluginName)@$($Dep.marketplace)"
            if ($st.Plugins.ContainsKey($key)) {
                if ($st.Plugins[$key]) { $state = 'OK'; $detail = 'plugin actif' } else { $state = 'Désactivé'; $detail = 'plugin installé mais désactivé' }
            }
            elseif ($present -gt 0) { $state = 'OK'; $detail = 'copie locale (hors plugin)' }
            else {
                $cache = Join-Path $script:ClaudeDir "plugins\cache\$($Dep.marketplace)\$($Dep.pluginName)"
                if (Test-Path -LiteralPath $cache) { $state = 'Cache obsolète'; $detail = 'cache présent, plugin non installé' }
            }
            if ($state -eq 'OK' -and $st.Plugins.ContainsKey($key)) {
                foreach ($sp in @($Dep.shadowCheckPaths)) {
                    if ($sp -and (Test-Path -LiteralPath (Expand-Path $sp))) { $state = 'Doublon/Shadow'; $detail = "copie locale masque le plugin : $sp" }
                }
            }
        }
        { $_ -in 'mcp-http', 'mcp-stdio' } {
            if ($st.Mcp -contains $Dep.mcpName) { $state = 'OK'; $detail = 'MCP configuré' }
        }
        default {
            if ($Dep.installMethod -eq 'pip' -and $st.PipDesloppify) { $state = 'OK'; $detail = 'paquet pip présent' }
            elseif ($Dep.mcpName -and ($st.Mcp -contains $Dep.mcpName)) { $state = 'OK'; $detail = 'MCP configuré' }
            elseif ($detect.Count -gt 0) {
                if ($present -eq $detect.Count) { $state = 'OK'; $detail = "$present/$($detect.Count) skills présentes" }
                elseif ($present -gt 0) { $state = 'Partiel'; $detail = "$present/$($detect.Count) skills présentes" }
            }
        }
    }
    return [pscustomobject]@{
        Id = $Dep.id; Groupe = $Dep.group; Méthode = $Dep.installMethod; Requis = [bool]$Dep.required
        Vérifié = [bool]$Dep.verified; État = $state; Détail = $detail; Dep = $Dep
    }
}

function Get-AllStates($Deps) { return @($Deps | ForEach-Object { Get-DepState $_ }) }

function Select-Deps([switch]$IncludeMcp) {
    $all = @($script:Manifest.dependencies)
    if ($Ids -and $Ids.Count -gt 0) {
        $sel = @($all | Where-Object { $Ids -contains $_.id })
        foreach ($i in $Ids) { if (-not ($all | Where-Object { $_.id -eq $i })) { Write-Log "Id inconnu : $i" 'WARN' } }
        return $sel
    }
    if ($Group -eq 'all') {
        if ($IncludeMcp) { return $all }
        return @($all | Where-Object { $_.group -ne 'mcp' })
    }
    return @($all | Where-Object { $_.group -eq $Group })
}

function Show-StatusTable($States) {
    $t = $States | Select-Object Id, Groupe, Méthode, Requis, Vérifié, État, Détail | Format-Table -AutoSize | Out-String -Width 220
    foreach ($l in ($t -split "`r?`n")) { if ($l.Trim()) { Write-Log $l } }
}

# ----------------------------------------------------------------------------
# Installation / mise à jour / désinstallation
# ----------------------------------------------------------------------------
function Expand-Args([object[]]$Raw) {
    $out = @()
    foreach ($a in $Raw) {
        $s = [string]$a
        if ($s -eq '{scopeFlag}') { if ($Scope -eq 'user') { $out += '-g' }; continue }
        $out += ($s -replace '\{scope\}', $Scope)
    }
    return , $out
}

function Get-WorkDir { if ($Scope -eq 'project') { return $ProjectPath } else { return $null } }

function Invoke-Commands($Commands, [string]$Id) {
    $allOk = $true
    foreach ($c in @($Commands)) {
        $a = Expand-Args @($c.args)
        $r = Invoke-External $c.exe $a (Get-WorkDir)
        if (-not $r.Ok) {
            if ($c.optional) { Write-Log "Étape optionnelle en échec : $($c.exe)" 'WARN' } else { $allOk = $false; break }
        }
    }
    return $allOk
}

function Install-ByMethod($Spec, $Dep) {
    $method = $Dep.installMethod
    $wd = Get-WorkDir
    switch ($method) {
        'plugin' {
            if ($Dep.marketplace -ne 'claude-plugins-official' -and ((Get-InstalledState).Marketplaces -notcontains $Dep.marketplace)) {
                $r = Invoke-External 'claude' @('plugin', 'marketplace', 'add', $Dep.repo) $wd
                if (-not $r.Ok -and $r.Output -notmatch 'already') { return 'fail' }
            }
            $r = Invoke-External 'claude' @('plugin', 'install', "$($Dep.pluginName)@$($Dep.marketplace)", '--scope', $Scope) $wd
            if ($r.Ok -or $r.Output -match 'already') { return 'ok' } else { return 'fail' }
        }
        'npx-skills' {
            $names = @($Dep.skillNames | Where-Object { $_ })
            if ($names.Count -eq 0) { $names = @($null) }
            $okN = 0
            foreach ($n in $names) {
                if ($n -and (Test-SkillPresent $n)) { Write-Log "Skill '$n' déjà présente : conservée."; $okN++; continue }
                $a = @('-y', 'skills', 'add', $Dep.repo)
                if ($n) { $a += @('--skill', $n) }
                if ($Scope -eq 'user') { $a += '-g' }
                $a += @('-a', 'claude-code', '--copy', '-y')
                $r = Invoke-External 'npx' $a $wd
                if ($r.Ok) { $okN++ } else { Write-Log "Échec pour la skill '$n'" 'WARN' }
            }
            if ($okN -eq $names.Count) { return 'ok' } elseif ($okN -gt 0) { return 'partial' } else { return 'fail' }
        }
        'mcp-http' {
            $r = Invoke-External 'claude' @('mcp', 'add', '--transport', 'http', $Dep.mcpName, $Dep.url, '--scope', $Scope) $wd
            if ($r.Ok -or $r.Output -match 'already exists') { return 'ok' } else { return 'fail' }
        }
        'mcp-stdio' {
            $a = @('mcp', 'add', $Dep.mcpName, '--scope', $Scope, '--')
            if ($Dep.command -eq 'npx') { $a += @('cmd', '/c', 'npx') } else { $a += $Dep.command }
            $a += @($Dep.args)
            $r = Invoke-External 'claude' $a $wd
            if ($r.Ok -or $r.Output -match 'already exists') { return 'ok' } else { return 'fail' }
        }
        default { if (Invoke-Commands $Dep.commands $Dep.id) { return 'ok' } else { return 'fail' } }
    }
}

function Install-Dep($Dep) {
    $id = $Dep.id
    if (-not $Dep.verified -and -not $script:AllowUnv) {
        Write-Log "IGNORÉ $id : commande non vérifiée (ajouter -AllowUnverified). $($Dep.verificationNote)" 'WARN'
        Add-Summary $id 'install' 'ignoré (non vérifié)'; return
    }
    if ((Get-DepState $Dep).État -eq 'OK') {
        Write-Log "$id : déjà présent, rien à installer (utiliser -Action Update pour mettre à jour)." 'OK'
        Add-Summary $id 'install' 'déjà présent'; return
    }
    $bad = @(Get-FailedPrereqs $Dep)
    if ($bad.Count -gt 0) {
        Write-Log "IGNORÉ $id : prérequis manquants ($(($bad | ForEach-Object { $_.Reason }) -join '; '))" 'WARN'
        Add-Summary $id 'install' 'prérequis manquants'; return
    }
    $needsClaude = ($Dep.installMethod -in 'plugin', 'mcp-http', 'mcp-stdio')
    $claudeOk = (Get-Tool 'claude').Present
    foreach ($sp in @($Dep.shadowCheckPaths)) {
        if ($sp -and (Test-Path -LiteralPath (Expand-Path $sp))) { Write-Log "Attention $id : une copie locale existe déjà ($sp) ; elle masquera le plugin." 'WARN' }
    }
    if ($Dep.installMethod -eq 'npm-cli') {
        $existing = @(@($Dep.detectSkills) | Where-Object { $_ -and (Test-SkillPresent $_) })
        if ($existing.Count -gt 0 -and -not (Confirm-Action "$id : des skills existent déjà ($($existing -join ', ')). Les écraser ?")) {
            Add-Summary $id 'install' 'ignoré (copie existante conservée)'; return
        }
    }
    $result = 'fail'
    if ($needsClaude -and -not $claudeOk) {
        Write-Log "$id : CLI 'claude' introuvable (Claude Desktop seul ?)." 'WARN'
        if ($Dep.fallback) {
            Write-Log "Utilisation du repli sans CLI claude."
            if (Invoke-Commands $Dep.fallback.commands $id) { $result = 'ok' }
        }
        else { Add-Summary $id 'install' 'ignoré (CLI claude requise)'; return }
    }
    else {
        $result = Install-ByMethod $null $Dep
        if ($result -eq 'fail' -and $Dep.fallback) {
            Write-Log "$id : échec, essai du repli." 'WARN'
            if (Invoke-Commands $Dep.fallback.commands $id) { $result = 'ok' }
        }
    }
    $label = switch ($result) { 'ok' { 'OK' } 'partial' { 'Partiel' } default { 'Échec' } }
    Write-Log "$id : $label" $(if ($result -eq 'ok') { 'OK' } else { 'WARN' })
    Add-Summary $id 'install' $(if ($script:DryRunOn) { "simulé ($label)" } else { $label })
}

function Invoke-Install($Deps) {
    $missingSys = @()
    foreach ($d in $Deps) {
        if (-not $d.verified -and -not $script:AllowUnv) { continue }
        foreach ($f in (Get-FailedPrereqs $d)) {
            if ($f.Tool -in 'node', 'git', 'python', 'ffmpeg', 'chrome') { $missingSys += $f.Tool }
        }
    }
    $missingSys = @($missingSys | Select-Object -Unique)
    if ($missingSys.Count -gt 0) {
        Write-Log "Prérequis système à installer ou mettre à jour : $($missingSys -join ', ')" 'WARN'
        Request-SystemPrereqs $missingSys
    }
    foreach ($d in $Deps) { Install-Dep $d }
    Reset-State
}

function Invoke-Update($Deps) {
    $states = @(Get-AllStates $Deps | Where-Object { $_.État -in 'OK', 'Désactivé', 'Partiel', 'Doublon/Shadow', 'Cache obsolète' })
    if ($states.Count -eq 0) { Write-Log 'Rien à mettre à jour : aucune dépendance installée dans la sélection.' 'WARN'; return }
    $claudeOk = (Get-Tool 'claude').Present
    $plugs = @($states | Where-Object { $_.Dep.installMethod -eq 'plugin' -and (Get-InstalledState).Plugins.ContainsKey("$($_.Dep.pluginName)@$($_.Dep.marketplace)") })
    if ($plugs.Count -gt 0 -and $claudeOk) {
        [void](Invoke-External 'claude' @('plugin', 'marketplace', 'update'))
        foreach ($s in $plugs) {
            $r = Invoke-External 'claude' @('plugin', 'update', "$($s.Dep.pluginName)@$($s.Dep.marketplace)")
            Add-Summary $s.Id 'update' $(if ($r.Ok) { 'OK' } else { 'Échec' })
        }
    }
    elseif ($plugs.Count -gt 0) { Write-Log "CLI 'claude' absente : mise à jour des plugins impossible depuis ce script." 'WARN' }
    $npx = @($states | Where-Object { $_.Dep.installMethod -eq 'npx-skills' })
    if ($npx.Count -gt 0) {
        [void](Invoke-External 'npx' @('-y', 'skills', 'check'))
        $r = Invoke-External 'npx' @('-y', 'skills', 'update', '-g', '-y')
        foreach ($s in $npx) { Add-Summary $s.Id 'update' $(if ($r.Ok) { 'OK' } else { 'Échec' }) }
    }
    foreach ($s in $states) {
        if ($s.Dep.updateCommands) {
            $ok = Invoke-Commands $s.Dep.updateCommands $s.Id
            Add-Summary $s.Id 'update' $(if ($ok) { 'OK' } else { 'Échec' })
        }
    }
    Reset-State
}

function Invoke-Uninstall($Deps) {
    $states = @(Get-AllStates $Deps | Where-Object { $_.État -ne 'Absent' })
    if ($states.Count -eq 0) { Write-Log 'Rien à désinstaller dans la sélection.' 'WARN'; return }
    $detail = ($states | ForEach-Object {
            $sk = @(@($_.Dep.detectSkills) | Where-Object { $_ -and (Test-SkillPresent $_) })
            if ($_.Dep.installMethod -eq 'npx-skills' -and $sk.Count -gt 0) { "$($_.Id) [skills : $($sk -join ', ')]" } else { $_.Id }
        }) -join "`n"
    if (-not (Confirm-Action ("Désinstaller (supprime les skills listées, même si elles ont été installées à la main) :`n" + $detail + "`n`nContinuer ?"))) {
        Write-Log 'Désinstallation annulée.' 'WARN'; return
    }
    $wd = Get-WorkDir
    foreach ($s in $states) {
        $d = $s.Dep; $ok = $true
        if ($d.uninstallCommands) { $ok = Invoke-Commands $d.uninstallCommands $d.id }
        else {
            switch ($d.installMethod) {
                'plugin' {
                    if ((Get-Tool 'claude').Present) { $ok = (Invoke-External 'claude' @('plugin', 'uninstall', "$($d.pluginName)@$($d.marketplace)", '--scope', $Scope) $wd).Ok }
                    else { Write-Log "$($d.id) : CLI claude absente, désinstaller depuis l'interface." 'WARN'; $ok = $false }
                }
                'npx-skills' {
                    foreach ($n in @(@($d.detectSkills) | Where-Object { $_ -and (Test-SkillPresent $_) })) {
                        $a = @('-y', 'skills', 'remove', $n); if ($Scope -eq 'user') { $a += '-g' }; $a += @('-a', 'claude-code', '-y')
                        if (-not (Invoke-External 'npx' $a $wd).Ok) { $ok = $false }
                    }
                }
                { $_ -in 'mcp-http', 'mcp-stdio' } {
                    if ((Get-Tool 'claude').Present) { $ok = (Invoke-External 'claude' @('mcp', 'remove', $d.mcpName, '--scope', $Scope) $wd).Ok }
                    else { $ok = $false }
                }
                default {
                    Write-Log "$($d.id) : pas de commande de désinstallation connue. Supprimez à la main les dossiers de skills correspondants dans ~/.claude/skills." 'WARN'
                    $ok = $false
                }
            }
        }
        Add-Summary $d.id 'uninstall' $(if ($ok) { 'OK' } else { 'à finir à la main' })
        $lock = Join-Path $ProjectPath 'skills-lock.json'
        if ((Test-Path -LiteralPath $lock) -and ((Get-Content -LiteralPath $lock -Raw) -match [regex]::Escape($d.id))) {
            Write-Log "Attention : $lock contient encore une entrée pour '$($d.id)'." 'WARN'
        }
    }
    if ($RemoveOrphanMarketplaces) {
        Reset-State
        $st = Get-InstalledState
        $used = @($st.Plugins.Keys | ForEach-Object { ($_ -split '@')[-1] } | Select-Object -Unique)
        foreach ($m in $st.Marketplaces) {
            if ($m -ne 'claude-plugins-official' -and $used -notcontains $m -and (Confirm-Action "Retirer le marketplace orphelin '$m' ?")) {
                [void](Invoke-External 'claude' @('plugin', 'marketplace', 'remove', $m))
            }
        }
    }
    Reset-State
}

# ----------------------------------------------------------------------------
# Réparation
# ----------------------------------------------------------------------------
function Invoke-Repair {
    $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
    $all = @($script:Manifest.dependencies)
    $keys = @($all | Where-Object { $_.installMethod -eq 'plugin' } | ForEach-Object { "$($_.pluginName)@$($_.marketplace)" })
    # 1. plugins désactivés
    $sp = Join-Path $script:ClaudeDir 'settings.json'
    $s = Read-JsonFile $sp
    if ($s -and $s.PSObject.Properties['enabledPlugins']) {
        $off = @($s.enabledPlugins.PSObject.Properties | Where-Object { $_.Value -eq $false -and $keys -contains $_.Name })
        if ($off.Count -gt 0) {
            Write-Log "Plugins désactivés dans settings.json : $(($off | ForEach-Object { $_.Name }) -join ', ')" 'WARN'
            if (Confirm-Action 'Réactiver ces plugins (sauvegarde .bak créée) ?') {
                if ($script:DryRunOn) { Write-Log "[DRY-RUN] réactivation + sauvegarde $sp.bak-$ts" 'DRY' }
                else {
                    Copy-Item -LiteralPath $sp -Destination "$sp.bak-$ts"
                    foreach ($p in $off) { $s.enabledPlugins.PSObject.Properties[$p.Name].Value = $true }
                    [IO.File]::WriteAllText($sp, ($s | ConvertTo-Json -Depth 30), (New-Object Text.UTF8Encoding($false)))
                    Write-Log 'Plugins réactivés.' 'OK'
                }
                Add-Summary 'settings.json' 'repair' 'plugins réactivés'
            }
        }
        else { Write-Log 'Aucun plugin du manifeste désactivé dans settings.json.' 'OK' }
    }
    else { Write-Log "settings.json sans enabledPlugins : rien à réactiver." }
    # 2. dossiers de plugins / cache
    $pdir = Join-Path $script:ClaudeDir 'plugins'
    if (-not (Test-Path -LiteralPath (Join-Path $pdir 'marketplaces')) -and -not (Test-Path -LiteralPath (Join-Path $pdir 'known_marketplaces.json'))) {
        Write-Log "Aucun marketplace local ($pdir) : les plugins doivent être réinstallés (Action Install)." 'WARN'
    }
    $cache = Join-Path $pdir 'cache'
    if (Test-Path -LiteralPath $cache) {
        $bad = @()
        foreach ($m in Get-ChildItem -LiteralPath $cache -Directory -ErrorAction SilentlyContinue) {
            foreach ($pl in Get-ChildItem -LiteralPath $m.FullName -Directory -ErrorAction SilentlyContinue) {
                foreach ($v in Get-ChildItem -LiteralPath $pl.FullName -Directory -ErrorAction SilentlyContinue) {
                    $has = (Test-Path -LiteralPath (Join-Path $v.FullName '.claude-plugin\plugin.json')) -or (Test-Path -LiteralPath (Join-Path $v.FullName 'skills'))
                    if (-not $has) { $bad += $v.FullName }
                }
            }
        }
        if ($bad.Count -gt 0) {
            Write-Log "Entrées de cache corrompues ou vides : $($bad.Count)" 'WARN'
            if (Confirm-Action "Déplacer le cache vers cache.bak-$ts (réversible) ?") {
                if ($script:DryRunOn) { Write-Log "[DRY-RUN] Rename $cache -> cache.bak-$ts" 'DRY' }
                else { Rename-Item -LiteralPath $cache -NewName "cache.bak-$ts"; Write-Log 'Cache déplacé.' 'OK' }
                Add-Summary 'plugins/cache' 'repair' 'sauvegardé'
            }
        }
        else { Write-Log 'Cache des plugins sans entrée corrompue.' 'OK' }
    }
    else { Write-Log 'Pas de dossier plugins/cache.' }
    # 3. doublons locaux qui masquent un plugin
    $st = Get-InstalledState
    foreach ($d in $all) {
        if ($d.installMethod -ne 'plugin') { continue }
        if (-not $st.Plugins.ContainsKey("$($d.pluginName)@$($d.marketplace)")) { continue }
        foreach ($p in @($d.shadowCheckPaths)) {
            $full = Expand-Path $p
            if ($p -and (Test-Path -LiteralPath $full)) {
                Write-Log "Doublon : $full masque le plugin $($d.id)." 'WARN'
                if (Confirm-Action "Renommer $full en .disabled-$ts ?") {
                    if ($script:DryRunOn) { Write-Log "[DRY-RUN] Rename $full" 'DRY' }
                    else { Rename-Item -LiteralPath $full -NewName ((Split-Path $full -Leaf) + ".disabled-$ts") }
                    Add-Summary $d.id 'repair' 'doublon renommé'
                }
            }
        }
    }
    # 4. liens cassés dans ~/.claude/skills
    $sk = Join-Path $script:ClaudeDir 'skills'
    if (Test-Path -LiteralPath $sk) {
        foreach ($i in Get-ChildItem -LiteralPath $sk -Force -ErrorAction SilentlyContinue | Where-Object { $_.LinkType }) {
            $tgt = @($i.Target)[0]
            if ($tgt -and -not (Test-Path -LiteralPath $tgt)) { Write-Log "Lien cassé : $($i.Name) -> $tgt" 'WARN' }
        }
    }
    Reset-State
}

# ----------------------------------------------------------------------------
# Interface graphique (WinForms natif)
# ----------------------------------------------------------------------------
function Show-Gui {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $script:GuiMode = $true

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'frontend-orchestrator : gestionnaire de skills'
    $form.Size = New-Object System.Drawing.Size(1120, 780)
    $form.StartPosition = 'CenterScreen'
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $bar = New-Object System.Windows.Forms.FlowLayoutPanel
    $bar.Dock = 'Top'; $bar.Height = 78; $bar.Padding = New-Object System.Windows.Forms.Padding(6)
    $lv = New-Object System.Windows.Forms.ListView
    $lv.Dock = 'Fill'; $lv.View = 'Details'; $lv.CheckBoxes = $true; $lv.FullRowSelect = $true; $lv.GridLines = $true; $lv.ShowGroups = $true
    foreach ($c in @(@('Nom', 250), @('Méthode', 90), @('Requis', 60), @('Vérifié', 70), @('État', 120), @('Détail', 480))) {
        [void]$lv.Columns.Add($c[0], $c[1])
    }
    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Multiline = $true; $txt.ReadOnly = $true; $txt.ScrollBars = 'Vertical'; $txt.Dock = 'Bottom'; $txt.Height = 230
    $txt.Font = New-Object System.Drawing.Font('Consolas', 9)
    $script:GuiLog = $txt
    $script:LogSink = {
        param($line, $level)
        if ($script:GuiLog) { $script:GuiLog.AppendText($line + [Environment]::NewLine); [System.Windows.Forms.Application]::DoEvents() }
    }

    $groups = @{}
    foreach ($g in @('core-orchestrator', 'anti-slop', 'code-copy', 'mcp')) {
        $lg = New-Object System.Windows.Forms.ListViewGroup($g, $g)
        [void]$lv.Groups.Add($lg); $groups[$g] = $lg
    }
    $script:GuiList = $lv
    $dry = New-Object System.Windows.Forms.CheckBox
    $dry.Text = 'Simuler (Dry-Run)'; $dry.AutoSize = $true; $dry.Margin = New-Object System.Windows.Forms.Padding(12, 8, 6, 0)

    $colors = @{
        'OK' = [System.Drawing.Color]::FromArgb(198, 239, 206); 'Désactivé' = [System.Drawing.Color]::FromArgb(255, 235, 156)
        'Absent' = [System.Drawing.Color]::FromArgb(255, 199, 206); 'Doublon/Shadow' = [System.Drawing.Color]::FromArgb(225, 205, 245)
        'Cache obsolète' = [System.Drawing.Color]::FromArgb(235, 215, 190); 'Partiel' = [System.Drawing.Color]::FromArgb(255, 235, 156)
    }
    $script:GuiStates = @()
    $refresh = {
        Reset-State
        $script:ToolCache.Clear()
        $script:GuiList.Items.Clear()
        $script:GuiStates = Get-AllStates @($script:Manifest.dependencies)
        foreach ($s in $script:GuiStates) {
            $it = New-Object System.Windows.Forms.ListViewItem($s.Dep.name)
            $it.UseItemStyleForSubItems = $false
            [void]$it.SubItems.Add($s.Méthode); [void]$it.SubItems.Add($(if ($s.Requis) { 'oui' } else { 'non' }))
            [void]$it.SubItems.Add($(if ($s.Vérifié) { 'oui' } else { 'non' }))
            $b = $it.SubItems.Add($s.État)
            if ($colors.ContainsKey($s.État)) { $b.BackColor = $colors[$s.État] }
            [void]$it.SubItems.Add($s.Détail)
            $it.Tag = $s.Id
            $it.Group = $groups[$s.Groupe]
            $it.Checked = [bool]$s.Dep.defaultSelected -and ($s.État -ne 'OK')
            [void]$script:GuiList.Items.Add($it)
        }
    }
    $script:GuiRefresh = $refresh

    $run = {
        param([string]$what)
        $sel = @($script:GuiList.CheckedItems | ForEach-Object { $_.Tag })
        if ($what -ne 'Update' -and $what -ne 'Repair' -and $sel.Count -eq 0) { [void][System.Windows.Forms.MessageBox]::Show('Cochez au moins une ligne.'); return }
        $script:DryRunOn = $dry.Checked
        $script:Ids = $sel
        Set-Variable -Name Ids -Value $sel -Scope Script
        $deps = @($script:Manifest.dependencies | Where-Object { $sel -contains $_.id })
        $unv = @($deps | Where-Object { -not $_.verified })
        $script:AllowUnv = $false
        if ($unv.Count -gt 0 -and $what -eq 'Install') {
            $msg = "Commandes non vérifiées : " + (($unv | ForEach-Object { $_.id }) -join ', ') + "`nLes installer quand même ?"
            if ([System.Windows.Forms.MessageBox]::Show($msg, 'Non vérifié', 'YesNo', 'Warning') -eq 'Yes') { $script:AllowUnv = $true }
        }
        foreach ($b in $bar.Controls) { $b.Enabled = $false }
        try {
            $script:Summary.Clear()
            switch ($what) {
                'Install' { Invoke-Install $deps }
                'Update' { Invoke-Update $(if ($deps.Count) { $deps } else { @($script:Manifest.dependencies | Where-Object { $_.group -ne 'mcp' }) }) }
                'Uninstall' { Invoke-Uninstall $deps }
                'Repair' { Invoke-Repair }
            }
            Write-Summary
        }
        catch { Write-Log "Erreur : $($_.Exception.Message)" 'ERROR' }
        finally { foreach ($b in $bar.Controls) { $b.Enabled = $true }; & $script:GuiRefresh }
    }
    $script:GuiRun = $run

    function New-Btn([string]$Text, [scriptblock]$Click) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $Text; $b.AutoSize = $true; $b.Height = 30; $b.Margin = New-Object System.Windows.Forms.Padding(3)
        $b.Add_Click($Click); return $b
    }
    [void]$bar.Controls.Add((New-Btn 'Analyser' { & $script:GuiRefresh; Write-Log 'Analyse terminée.' 'OK' }))
    [void]$bar.Controls.Add((New-Btn 'Installer sélection' { & $script:GuiRun 'Install' }))
    [void]$bar.Controls.Add((New-Btn 'Tout mettre à jour' { & $script:GuiRun 'Update' }))
    [void]$bar.Controls.Add((New-Btn 'Désinstaller sélection' { & $script:GuiRun 'Uninstall' }))
    [void]$bar.Controls.Add((New-Btn 'Réparer' { & $script:GuiRun 'Repair' }))
    [void]$bar.Controls.Add($dry)
    foreach ($g in @('core-orchestrator', 'anti-slop', 'code-copy', 'mcp')) {
        $gg = $g
        [void]$bar.Controls.Add((New-Btn "Cocher : $gg" ({ foreach ($i in $script:GuiList.Items) { $i.Checked = ($i.Group.Name -eq $gg) } }.GetNewClosure())))
    }
    [void]$bar.Controls.Add((New-Btn 'Tout décocher' { foreach ($i in $script:GuiList.Items) { $i.Checked = $false } }))

    $form.Controls.Add($lv); $form.Controls.Add($txt); $form.Controls.Add($bar)
    $form.Add_Shown({ & $script:GuiRefresh; Write-Log "Journal : $($script:LogFile)"; if (-not (Get-Tool 'claude').Present) { Write-Log "CLI 'claude' introuvable : les installations de plugins passeront par les replis npx." 'WARN' } })
    if ($GuiSelfTest) {
        & $refresh
        $n = $script:GuiList.Items.Count
        $form.Dispose()
        Write-Host "GUI self-test OK : $n lignes construites."
        return
    }
    [void]$form.ShowDialog()
}

function Write-Summary {
    if ($script:Summary.Count -gt 0) {
        $t = $script:Summary | Format-Table -AutoSize | Out-String -Width 200
        foreach ($l in ($t -split "`r?`n")) { if ($l.Trim()) { Write-Log $l } }
    }
    if ($script:DryRunOn) { Write-Log 'Simulation : aucune modification effectuée.' 'DRY' }
    else { Write-Log 'Terminé. Lancez /reload-plugins dans Claude Code ou redémarrez Claude Desktop pour charger les changements.' 'OK' }
    Write-Log "Journal : $($script:LogFile)"
}

# ----------------------------------------------------------------------------
# Programme principal
# ----------------------------------------------------------------------------
try {
    if (-not (Test-Path -LiteralPath $script:ManifestFile)) { throw "Manifeste introuvable : $($script:ManifestFile)" }
    $script:Manifest = Get-Content -LiteralPath $script:ManifestFile -Raw -Encoding UTF8 | ConvertFrom-Json

    if ($Action -eq 'InstallSystemPrereqs' -or $InstallSystemPrereqs) {
        $tools = @($MissingTools -split '[,; ]+' | Where-Object { $_ })
        if ($tools.Count -eq 0) { throw 'Aucun outil indiqué (-MissingTools).' }
        Install-SystemPrereqs -Tools $tools
        Write-Summary
        Start-Sleep -Seconds 2
        return
    }

    if (Test-IsAdmin) {
        Write-Log "ATTENTION : ce script tourne en administrateur. Les fichiers de $($script:ClaudeDir) risquent d'appartenir à l'administrateur. Relancez dans un terminal normal." 'WARN'
        if (-not (Confirm-Action 'Continuer quand même ?')) { return }
    }

    Write-Log "Action=$Action Groupe=$Group Scope=$Scope DryRun=$($script:DryRunOn) | PowerShell $($PSVersionTable.PSVersion)"

    if ($Gui -or $GuiSelfTest) { Show-Gui; return }

    switch ($Action) {
        'Status' {
            $deps = Select-Deps -IncludeMcp
            $claude = Get-Tool 'claude'
            Write-Log ("claude CLI : {0} | node : {1} | python : {2} | git : {3}" -f $(if ($claude.Present) { $claude.Version } else { 'ABSENT' }),
                $(if ((Get-Tool 'node').Present) { (Get-Tool 'node').Version } else { 'absent' }),
                $(if ((Get-Tool 'python').Present) { (Get-Tool 'python').Version } else { 'absent' }),
                $(if ((Get-Tool 'git').Present) { (Get-Tool 'git').Version } else { 'absent' }))
            if ($DeepCheck) { [void](Invoke-External 'npx' @('-y', 'skills', 'list', '-g') -ReadOnly); if ($claude.Present) { [void](Invoke-External 'claude' @('mcp', 'list') -ReadOnly) } }
            Show-StatusTable (Get-AllStates $deps)
        }
        'Install' { Invoke-Install (Select-Deps); Write-Summary }
        'Update' { Invoke-Update (Select-Deps); Write-Summary }
        'Uninstall' { Invoke-Uninstall (Select-Deps); Write-Summary }
        'Repair' { Invoke-Repair; Write-Summary }
    }
}
catch {
    Write-Log "Erreur fatale : $($_.Exception.Message)" 'ERROR'
    exit 1
}
