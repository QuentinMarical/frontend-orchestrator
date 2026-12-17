@echo off
rem Lance le gestionnaire en mode graphique avec les droits de l'utilisateur courant (pas d'administrateur).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0manage-skills.ps1" -Gui
