# get.ps1: download this kit (no sign-in needed) and start the bootstrap. One line in Terminal:
#   powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/rayistern/new-machine-setup/main/windows/get.ps1 | iex"
$ErrorActionPreference = "Stop"
$dest = Join-Path $env:USERPROFILE "new-machine-setup"
$zip = Join-Path $env:TEMP "new-machine-setup.zip"
Invoke-WebRequest https://github.com/rayistern/new-machine-setup/archive/refs/heads/main.zip -OutFile $zip
if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
Expand-Archive $zip -DestinationPath $env:TEMP -Force
Move-Item (Join-Path $env:TEMP "new-machine-setup-main") $dest
Remove-Item $zip
Write-Host "==> Kit downloaded to $dest"
Set-ExecutionPolicy -Scope Process Bypass -Force
& (Join-Path $dest "windows\bootstrap.ps1")
