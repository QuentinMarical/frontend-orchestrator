# Installateur des dépendances de frontend-orchestrator

Diagnostique, installe, met à jour, répare et désinstalle les skills et MCP appelés par l'orchestrateur.
Windows PowerShell 5.1 et PowerShell 7+ (testé en 5.1 uniquement).

## Fichiers

| Fichier | Rôle |
|---|---|
| `dependencies.json` | Manifeste déclaratif : 19 dépendances en 4 groupes, avec `verified` et `verificationNote` |
| `manage-skills.ps1` | Script principal (CLI et GUI) |
| `manage-skills.cmd` | Double-clic : ouvre la GUI avec vos droits utilisateur |

## Utilisation

Double-cliquez `manage-skills.cmd`, ou en ligne de commande :

```powershell
.\manage-skills.ps1 -Action Status                                   # diagnostic, lecture seule
.\manage-skills.ps1 -Action Install -Group core-orchestrator -DryRun # simulation
.\manage-skills.ps1 -Action Install -Group core-orchestrator         # installation
.\manage-skills.ps1 -Action Install -Ids unslop,impeccable -AllowUnverified
.\manage-skills.ps1 -Action Update -Group all
.\manage-skills.ps1 -Action Repair
.\manage-skills.ps1 -Action Uninstall -Ids emilkowalski -RemoveOrphanMarketplaces
```

Paramètres : `-Action Status|Install|Update|Uninstall|Repair|InstallSystemPrereqs`, `-Group all|core-orchestrator|anti-slop|code-copy|mcp`, `-Ids`, `-Scope user|project` (défaut `user`), `-ProjectPath`, `-DryRun` (alias `-WhatIf`), `-Gui`, `-Yes` (sans question), `-AllowUnverified`, `-DeepCheck` (ajoute `npx skills list` et `claude mcp list`).

- `-Group all` couvre tout **sauf** le groupe `mcp`, qui se demande explicitement (`-Group mcp` ou `-Ids`). Dans la GUI, les MCP sont décochés.
- `Status` n'appelle pas `npx` par défaut (pas de téléchargement) : l'état vient des fichiers locaux et de `claude plugin list --json` si la CLI existe.
- États : `OK`, `Désactivé`, `Absent`, `Partiel`, `Doublon/Shadow`, `Cache obsolète`.

## Droits administrateur (UAC)

Le script ne demande **jamais** `#Requires -RunAsAdministrator` : `claude`, `npx`, `npm`, `pip` tournent avec vos droits pour ne pas corrompre les propriétaires de `%USERPROFILE%\.claude`. S'il est lancé par erreur en administrateur, il avertit et demande confirmation. Seule l'installation de prérequis système (Node, Git, Python, ffmpeg, Chrome) déclenche une élévation ciblée : après votre accord, `manage-skills.ps1 -Action InstallSystemPrereqs -MissingTools ...` est relancé en administrateur via `winget`, puis le `PATH` est rafraîchi dans la session non élevée.

## Commandes vérifiées ou non

Chaque entrée porte `verified` et `verificationNote`. Les commandes non confirmées (impeccable, unslop, humanizer-fr, MCP Figma/Playwright/chrome-devtools/Context7/21st, shadcn/Next.js Vercel) sont **refusées** sans `-AllowUnverified` ; la GUI affiche un avertissement. Corrigez `dependencies.json` si un dépôt a un autre nom. Écarts constatés avec la demande initiale :

- `heydamir/unslop` et `ferr079/humanizer-fr` : introuvables par recherche (alternative connue pour le français : `samber/cc-skills`, skill `humaniseur-fr`).
- `emil@emilkowalski` : plugin non retrouvé ; la route `npx skills add emilkowalski/skills` est utilisée.
- `desloppify` : le README documente `pip install --upgrade "desloppify[full]"` (Python 3.11+), pas la forme `git+https`.
- `claude plugin install unslop --marketplace ...` n'existe pas : le script ajoute le marketplace, puis installe `plugin@marketplace`.

## Sans CLI `claude` (Claude Desktop installé depuis le Microsoft Store)

La CLI n'est pas dans le `PATH` : les installations de type `plugin` et `mcp` utilisent leur **repli** (`npx skills add`, `uipro`, `npx plugins add`) quand il existe, sinon l'entrée est ignorée avec un message. Installez Claude Code CLI (documentation officielle) pour la gestion complète des plugins, ou installez les plugins depuis l'interface de Claude Desktop.

## Réparation

`Repair` : réactive les plugins `false` dans `settings.json` (sauvegarde `.bak-<date>`), déplace un `plugins/cache` corrompu vers `cache.bak-<date>` (réversible), propose de renommer une copie locale qui masque un plugin (`unslop`, etc.), signale les liens cassés dans `~/.claude/skills`. Tout est confirmé avant écriture.

## Dépannage

| Symptôme | Piste |
|---|---|
| Skills disparues après une mise à jour de l'appli | `-Action Status` : un état `Absent` avec `plugins/` vide indique un magasin de plugins réinitialisé ; `-Action Install` |
| `claude : introuvable` | Voir la section sans CLI |
| `npx` bloqué par la politique d'exécution | Le script utilise `npx.cmd` ; vérifier que Node est dans le `PATH` |
| Symlink refusé | Les installations `npx skills` utilisent `--copy` ; pour `uipro`, utiliser le repli CLI |
| Accents illisibles | Enregistrer `manage-skills.ps1` en UTF-8 avec BOM (déjà le cas) |
| Après installation | `/reload-plugins` dans Claude Code, ou redémarrer Claude Desktop |

Journaux : `%LOCALAPPDATA%\frontend-orchestrator\logs\`.
