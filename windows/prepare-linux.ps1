# prepare-linux.ps1: everything before the Linux installer, done from Windows.
# Run in an ADMINISTRATOR terminal. Each action is separate so Claude (or you) can run them one at a
# time and check in between. Actions that can lose data refuse to run without -Yes.
#
#   .\windows\prepare-linux.ps1 -Status                  what is ready and what isn't (changes nothing)
#   .\windows\prepare-linux.ps1 -FastStartupOff          turn off Fast Startup
#   .\windows\prepare-linux.ps1 -BitLockerOff -Yes       decrypt C: (dual boot needs this; takes a while)
#   .\windows\prepare-linux.ps1 -Shrink 150 -Yes         shrink C: to 150 GB, leaving the rest unallocated
#   .\windows\prepare-linux.ps1 -Download                download the Mint ISO and verify its SHA256
#   .\windows\prepare-linux.ps1 -ListUsb                 list USB disks
#   .\windows\prepare-linux.ps1 -WriteUsb 2 -Yes         ERASE USB disk number 2 and write the ISO to it
#   .\windows\prepare-linux.ps1 -BootUsb                 reboot into the firmware boot menu / USB
param(
  [switch]$Status, [switch]$FastStartupOff, [switch]$BitLockerOff, [int]$Shrink = 0,
  [switch]$Download, [switch]$ListUsb, [int]$WriteUsb = -1, [switch]$BootUsb, [switch]$Yes,
  [string]$MintVersion = "22.3", [string]$Edition = "cinnamon",
  [string]$Mirror = "https://mirrors.edge.kernel.org/linuxmint/stable"
)
$ErrorActionPreference = "Stop"
$iso = Join-Path $env:USERPROFILE "Downloads\linuxmint-$MintVersion-$Edition-64bit.iso"

function Need-Admin {
  $id = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
  if (-not $id.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Run this in an Administrator terminal (right-click Start > Terminal (Admin))."
  }
}
function Need-Yes($what) {
  if (-not $Yes) { throw "$what can lose data. Re-run with -Yes once the owner has said yes." }
}

if ($Status) {
  $c = Get-Partition -DriveLetter C
  $disk = Get-Disk -Number $c.DiskNumber
  $unalloc = $disk.Size - ((Get-Partition -DiskNumber $disk.Number | Measure-Object Size -Sum).Sum)
  "Disk $($disk.Number): $($disk.FriendlyName) $([math]::Round($disk.Size/1GB)) GB, $($disk.PartitionStyle), bus $($disk.BusType)"
  "C: is $([math]::Round($c.Size/1GB)) GB; unallocated on this disk: $([math]::Round($unalloc/1GB)) GB"
  "Can shrink C: down to about $([math]::Round((Get-PartitionSupportedSize -DriveLetter C).SizeMin/1GB)) GB"
  $fs = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power').HiberbootEnabled
  "Fast Startup: $(if ($fs -eq 1) { 'ON (turn off)' } else { 'off' })"
  try { $b = Get-BitLockerVolume -MountPoint C:; "BitLocker: $($b.VolumeStatus), protection $($b.ProtectionStatus), $($b.EncryptionPercentage)% encrypted" }
  catch { "BitLocker: unknown (run as Administrator)" }
  try { "Secure Boot: $(Confirm-SecureBootUEFI)" } catch { "Secure Boot: unknown" }
  "Mint ISO: $(if (Test-Path $iso) { "downloaded ($iso)" } else { 'not downloaded' })"
  if ($disk.BusType -eq 'RAID' -or (Get-CimInstance Win32_SCSIController | Where-Object Name -match 'RST|VMD|RAID')) {
    "WARNING: storage is in Intel RST/VMD/RAID mode. The Linux installer may not see the drive. See docs/install-linux.md section 3."
  }
}

if ($FastStartupOff) {
  Need-Admin
  Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' HiberbootEnabled 0
  "Fast Startup is off."
}

if ($BitLockerOff) {
  Need-Admin; Need-Yes "Turning off BitLocker"
  $b = Get-BitLockerVolume -MountPoint C:
  if ($b.VolumeStatus -eq 'FullyDecrypted') { "C: is not encrypted." }
  else {
    "Save the recovery key first: account.microsoft.com/devices/recoverykey (or 1Password)."
    Disable-BitLocker -MountPoint C: | Out-Null
    "Decryption started. Check progress with -Status; wait for 0% before shrinking."
  }
}

if ($Shrink -gt 0) {
  Need-Admin; Need-Yes "Shrinking C:"
  $b = Get-BitLockerVolume -MountPoint C: -ErrorAction SilentlyContinue
  if ($b -and $b.VolumeStatus -ne 'FullyDecrypted') { throw "C: is still encrypted ($($b.VolumeStatus)). Run -BitLockerOff and wait." }
  $target = [int64]$Shrink * 1GB
  $min = (Get-PartitionSupportedSize -DriveLetter C).SizeMin
  if ($target -lt $min) {
    throw "Windows can only shrink C: to $([math]::Round($min/1GB)) GB right now. Try: powercfg /h off, reboot, run again."
  }
  Resize-Partition -DriveLetter C -Size $target
  "C: is now $Shrink GB. The freed space is unallocated, ready for Linux."
}

if ($Download) {
  $base = "$Mirror/$MintVersion"
  $name = Split-Path $iso -Leaf
  if (-not (Test-Path $iso)) {
    "Downloading $name (about 3 GB)..."
    Start-BitsTransfer -Source "$base/$name" -Destination $iso
  }
  $sums = (Invoke-WebRequest "$base/sha256sum.txt" -UseBasicParsing).Content
  $want = ($sums -split "`n" | Where-Object { $_ -match [regex]::Escape($name) }) -replace '\s.*', ''
  $have = (Get-FileHash $iso -Algorithm SHA256).Hash.ToLower()
  if (-not $want) { throw "No checksum for $name in sha256sum.txt. Check the version." }
  if ($have -ne $want.Trim().ToLower()) { Remove-Item $iso; throw "Checksum MISMATCH: the download was deleted. Try again." }
  "Checksum OK: $iso"
}

if ($ListUsb) {
  Get-Disk | Where-Object BusType -eq 'USB' |
    Format-Table Number, FriendlyName, @{n='GB'; e={[math]::Round($_.Size/1GB)}}, PartitionStyle -AutoSize
}

if ($WriteUsb -ge 0) {
  Need-Admin; Need-Yes "Writing the USB stick (it is erased)"
  if (-not (Test-Path $iso)) { throw "Run -Download first." }
  $d = Get-Disk -Number $WriteUsb
  if ($d.BusType -ne 'USB') { throw "Disk $WriteUsb is $($d.BusType), not USB. Refusing." }
  if ($d.IsBoot -or $d.IsSystem) { throw "Disk $WriteUsb is a boot/system disk. Refusing." }
  if ($d.Size -gt 256GB) { throw "Disk $WriteUsb is larger than 256 GB; that is not a USB stick. Refusing." }
  "Erasing disk $WriteUsb ($($d.FriendlyName), $([math]::Round($d.Size/1GB)) GB) and writing the ISO..."
  Get-Partition -DiskNumber $WriteUsb -ErrorAction SilentlyContinue | Where-Object DriveLetter |
    ForEach-Object { Remove-PartitionAccessPath -DiskNumber $WriteUsb -PartitionNumber $_.PartitionNumber -AccessPath "$($_.DriveLetter):\" -ErrorAction SilentlyContinue }
  Clear-Disk -Number $WriteUsb -RemoveData -RemoveOEM -Confirm:$false
  mountvol /N | Out-Null   # don't auto-mount the stick's new partitions while it is being written
  # The Mint ISO is a hybrid image: a raw byte copy makes a bootable stick (what Rufus "DD mode" and Etcher do).
  $in = [IO.File]::OpenRead($iso)
  $out = New-Object IO.FileStream("\\.\PhysicalDrive$WriteUsb", [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::None, 4MB, [IO.FileOptions]::WriteThrough)
  $buf = New-Object byte[] (4MB); $done = 0
  try {
    while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
      if ($n % 512) { $pad = 512 - ($n % 512); [Array]::Clear($buf, $n, $pad); $n += $pad }
      $out.Write($buf, 0, $n); $done += $n
      Write-Progress -Activity "Writing USB" -PercentComplete ([math]::Min(100, $done * 100 / $in.Length))
    }
    $out.Flush()
  } finally { $in.Close(); $out.Close(); mountvol /E | Out-Null }
  "USB stick written. If it won't boot, write it with Rufus instead (setup.ps1 -LinuxPrep installs it)."
}

if ($BootUsb) {
  Need-Admin
  "Rebooting to the boot menu in 15 seconds. Pick the USB stick (it may be called 'UEFI: <stick name>')."
  "If no menu appears, hold the boot-menu key at power-on (see docs/install-linux.md)."
  # Windows' own "Use a device" menu: works on any UEFI machine without knowing the boot key.
  shutdown /r /o /t 15
}
