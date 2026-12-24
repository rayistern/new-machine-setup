# bootstrap.ps1: the only thing to run by hand on the new Windows machine.
# Installs Git (Claude Code on Windows needs Git Bash) and Claude Code, then starts Claude in this
# folder. Claude reads CLAUDE.md and does the rest: hardware check, app installs, Linux prep.
#
#   Right-click Start > Terminal, cd to this folder, then:
#     Set-ExecutionPolicy -Scope Process Bypass -Force
#     .\windows\bootstrap.ps1
$ErrorActionPreference = "Stop"
$kit = Split-Path -Parent $PSScriptRoot

function Have($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
              [Environment]::GetEnvironmentVariable("Path", "User") + ";$env:USERPROFILE\.local\bin"
}

if (-not (Have winget)) {
  Write-Host "winget is missing. Install 'App Installer' from the Microsoft Store, then run this again."
  exit 1
}
if (-not (Have git)) {
  Write-Host "==> Installing Git"
  winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements
  Refresh-Path
}
if (-not (Have claude)) {
  Write-Host "==> Installing Claude Code (official installer)"
  Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
  Refresh-Path
}
if (-not (Have claude)) {
  Write-Host "Claude Code installed but is not on PATH yet. Close this window, open a new Terminal here and run: claude"
  exit 0
}

Write-Host "==> Starting Claude in $kit. Sign in when it asks; it then follows CLAUDE.md."
Set-Location $kit
claude "Set up this new machine by following CLAUDE.md. Start with step 1."
