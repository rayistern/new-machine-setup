# hardware-info.ps1: print what the Linux install guide needs to know about this machine.
# Run in PowerShell (no admin needed, except the BitLocker line):
#   powershell -ExecutionPolicy Bypass -File hardware-info.ps1
# Paste the output back to Claude to fill in docs/install-linux.md.

$cs = Get-CimInstance Win32_ComputerSystem
$bios = Get-CimInstance Win32_BIOS
"Model:      $($cs.Manufacturer) $($cs.Model) ($((Get-CimInstance Win32_ComputerSystemProduct).Version))"
"BIOS:       $($bios.SMBIOSBIOSVersion)  boot mode: $(if ($env:firmware_type) { $env:firmware_type } else { (bcdedit /enum '{current}' | Select-String 'path').ToString() })"
"RAM:        $([math]::Round($cs.TotalPhysicalMemory / 1GB)) GB"
"CPU:        $((Get-CimInstance Win32_Processor).Name)"
"Graphics:   $((Get-CimInstance Win32_VideoController | ForEach-Object Name) -join '; ')"
"Network:    $((Get-CimInstance Win32_NetworkAdapter -Filter 'PhysicalAdapter=True' | ForEach-Object Name) -join '; ')"
"Drives:     $((Get-PhysicalDisk | ForEach-Object { "$($_.FriendlyName) $([math]::Round($_.Size / 1GB)) GB $($_.BusType)" }) -join '; ')"
# "RAID" bus type or an Intel RST/VMD controller means the Linux installer may not see the drive.
"Storage:    $((Get-CimInstance Win32_SCSIController | ForEach-Object Name) -join '; ')"
"Partitions: $((Get-Partition | ForEach-Object { "$($_.DriveLetter)$($_.Type) $([math]::Round($_.Size / 1GB))GB" }) -join '; ')"
"Free on C:  $([math]::Round((Get-PSDrive C).Free / 1GB)) GB"
"Modern Standby (S0): $(if ((powercfg /a) -match 'Standby \(S0 Low Power Idle\)') { 'yes' } else { 'no' })"
try { "BitLocker on C: $((Get-BitLockerVolume -MountPoint C: -ErrorAction Stop).ProtectionStatus)" }
catch { "BitLocker on C: run as administrator to check (or Settings > Privacy & security > Device encryption)" }
"Secure Boot: $(try { Confirm-SecureBootUEFI } catch { 'unknown (run as administrator)' })"
"Fast Startup: $(if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled -eq 1) { 'on (turn off before installing Linux)' } else { 'off' })"
