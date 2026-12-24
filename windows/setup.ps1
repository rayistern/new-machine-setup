<#
.SYNOPSIS
  Sets up the usual apps on a fresh Windows 11 machine with winget. Safe to run again:
  anything already installed is skipped.

.EXAMPLE
  Set-ExecutionPolicy -Scope Process Bypass -Force; .\windows\setup.ps1
  .\windows\setup.ps1 -DryRun        # show what would happen, change nothing
  .\windows\setup.ps1 -Dev           # also developer tools
  .\windows\setup.ps1 -LinuxPrep     # also Rufus, for making the Linux USB stick
#>
[CmdletBinding()]
param(
  [switch]$DryRun,
  [switch]$Dev,
  [switch]$LinuxPrep
)
$ErrorActionPreference = 'Stop'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Write-Host 'winget was not found. Open the Microsoft Store, update "App Installer", then run this again.' -ForegroundColor Red
  exit 1
}

# Id = winget package id, checked against the winget catalog (github.com/microsoft/winget-pkgs).
$apps = @(
  @{ Name = 'Brave browser';        Id = 'Brave.Brave' }
  @{ Name = 'Slack';                Id = 'SlackTechnologies.Slack' }
  @{ Name = '1Password';            Id = 'AgileBits.1Password' }
  @{ Name = '1Password CLI';        Id = 'AgileBits.1Password.CLI' }
  @{ Name = 'Tabby terminal';       Id = 'Eugeny.Tabby' }
  @{ Name = 'Windows Terminal';     Id = 'Microsoft.WindowsTerminal' }
  @{ Name = 'Git';                  Id = 'Git.Git' }
  @{ Name = 'Firefox';              Id = 'Mozilla.Firefox' }
  @{ Name = 'OBS Studio';           Id = 'OBSProject.OBSStudio' }
  @{ Name = 'Claude Code';          Id = 'Anthropic.ClaudeCode' }
  @{ Name = 'AutoHotkey (browser hotkeys)'; Id = 'AutoHotkey.AutoHotkey' }
  # WhatsApp replaces ZapZap (Linux only). Microsoft Store id: not checked the same way as the others.
  @{ Name = 'WhatsApp';             Id = '9NKSQGP7F2NH'; Source = 'msstore' }
)
if ($Dev) {
  $apps += @(
    @{ Name = 'GitHub CLI';         Id = 'GitHub.cli' }
    @{ Name = 'Cursor';             Id = 'Anysphere.Cursor' }
    @{ Name = 'Node.js LTS';        Id = 'OpenJS.NodeJS.LTS' }
    @{ Name = 'uv (Python tools)';  Id = 'astral-sh.uv' }
    @{ Name = 'Docker Desktop';     Id = 'Docker.DockerDesktop' }
  )
}
if ($LinuxPrep) {
  $apps += @( @{ Name = 'Rufus (USB writer)'; Id = 'Rufus.Rufus' } )
}

function Test-Installed($app) {
  $src = if ($app.Source) { $app.Source } else { 'winget' }
  winget list --id $app.Id --exact --source $src --accept-source-agreements *> $null
  return ($LASTEXITCODE -eq 0)
}

$failed = @()
foreach ($app in $apps) {
  $src = if ($app.Source) { $app.Source } else { 'winget' }
  if (Test-Installed $app) { Write-Host ("[ok]      {0} is already installed" -f $app.Name); continue }
  if ($DryRun) { Write-Host ("[dry-run] would install {0} ({1})" -f $app.Name, $app.Id); continue }
  Write-Host ("[install] {0} ({1})" -f $app.Name, $app.Id) -ForegroundColor Cyan
  winget install --id $app.Id --exact --source $src --silent --accept-package-agreements --accept-source-agreements
  if ($LASTEXITCODE -ne 0) { $failed += $app.Name; Write-Host ("[failed]  {0} (winget exit {1})" -f $app.Name, $LASTEXITCODE) -ForegroundColor Yellow }
}

# --- Git + SSH through the 1Password agent --------------------------------------------------
# 1Password serves keys on the standard Windows OpenSSH pipe, so Git must use Windows' own ssh.exe.
$winSsh = 'C:/Windows/System32/OpenSSH/ssh.exe'
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git -and (Test-Path "$env:ProgramFiles\Git\cmd\git.exe")) { $git = "$env:ProgramFiles\Git\cmd\git.exe" }
if ($git) {
  $current = & $git config --global core.sshCommand
  if ($current -eq $winSsh) { Write-Host '[ok]      Git already uses the Windows OpenSSH client' }
  elseif ($DryRun) { Write-Host "[dry-run] would set git core.sshCommand to $winSsh" }
  else { & $git config --global core.sshCommand $winSsh; Write-Host '[set]     Git now uses the Windows OpenSSH client' }
  if (-not (& $git config --global user.name))  { Write-Host '[todo]    git config --global user.name  "YOUR NAME"' -ForegroundColor Yellow }
  if (-not (& $git config --global user.email)) { Write-Host '[todo]    git config --global user.email "YOUR_EMAIL"' -ForegroundColor Yellow }
} else {
  Write-Host '[note]    Git is not on PATH yet. Open a new terminal and run this script once more.' -ForegroundColor Yellow
}

$agent = Get-Service ssh-agent -ErrorAction SilentlyContinue
if ($agent -and ($agent.Status -eq 'Running' -or $agent.StartType -ne 'Disabled')) {
  Write-Host '[todo]    The Windows "OpenSSH Authentication Agent" service is on. It blocks the 1Password agent.' -ForegroundColor Yellow
  Write-Host '          In an Administrator PowerShell:  Stop-Service ssh-agent; Set-Service ssh-agent -StartupType Disabled' -ForegroundColor Yellow
}

Write-Host @'

Next, by hand (sign-ins are never copied):
  1. 1Password: sign in. Settings > Developer > turn on "Use the SSH agent" and
     "Integrate with 1Password CLI". Create a vault named "Agent" holding only what Claude may use.
     Test in a NEW terminal:   ssh -T git@github.com      and      ssh YOUR_USER@YOUR_DROPLET_HOST
  2. Tabby: Settings > Profiles > new SSH profile for YOUR_DROPLET_HOST.
     Settings > SSH > Agent type: "Automatic" (it finds the 1Password agent pipe).
     On the server, attach your session with:   tmux new-session -AD -s NAME
  3. Brave: Settings > Sync > "I have a sync code" (get the code from Brave on the old laptop).
  4. Slack and WhatsApp: sign in.  Claude Code: run "claude" in a terminal and sign in.
  5. Browser hotkeys: double-click windows\browser-keys.ahk. To start it with Windows, press Win+R,
     type shell:startup, and put a shortcut to that file in the folder that opens.
  6. Night colour (replaces Redshift): Settings > System > Display > Night light.
  7. Not in winget: EARLY time tracker (download from the vendor's site).
'@

if ($failed.Count) { Write-Host ("`nFailed: " + ($failed -join ', ') + '. Run the script again, or install those by hand.') -ForegroundColor Yellow; exit 1 }
