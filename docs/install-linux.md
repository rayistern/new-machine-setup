# Putting Linux Mint on the new Windows machine

Quickest way to fill these in: on the new machine run `windows/hardware-info.ps1` and paste its output to Claude.

Fill in the blanks marked `FILL IN` once you know the hardware. The [questions](#questions-to-answer-first)
at the end decide which path you take.

- Model: `FILL IN (maker and exact model)`
- Graphics: `FILL IN (Intel / AMD / NVIDIA)`
- Wi-Fi chip: `FILL IN (Intel / MediaTek / Qualcomm / Realtek)`
- Drive size and RAM: `FILL IN`

To find these in Windows: Settings > System > About for the model and RAM, and Device Manager >
"Display adapters" and "Network adapters" for graphics and Wi-Fi.

## 1. Decide: replace Windows, or dual boot

| Your situation | Do this |
|---|---|
| You don't need any Windows-only program | **Replace Windows.** Linux gets the whole drive. Simplest, and nothing to run out of. |
| You need Windows now and then (one program, a firmware tool, a game) | **Dual boot**, and give Linux the large majority of the drive. |
| You're not sure | **Dual boot** with a small Windows (about 100 to 150 GB). You can delete Windows later and grow Linux into the space. |

**The lesson from the old laptop:** Linux was given 150 GB of a 1.8 TB drive and has been out of space
ever since (97% full), while 1.7 TB sat unused on the Windows side. Don't repeat that. Windows 11 with
a few programs is comfortable in 100 to 150 GB. Everything else goes to Linux.

**Which Linux:** Linux Mint Cinnamon, the current release from linuxmint.com. It is what the old laptop
runs, so `linux/setup.sh` can restore the panel, gestures and keyboard settings as they were. If the
machine is very new and the live USB shows no Wi-Fi or a broken screen, use Mint's "Edge" ISO (same
system, newer kernel). On another Ubuntu-based distro the apps still install, but the Cinnamon settings
are skipped.

## 2. Before you touch anything (in Windows)

Do these in order. Each one prevents a known way of getting locked out.

1. **Back up** anything on the new machine you care about. It's new, so this is probably nothing,
   but check Documents, Desktop and Downloads.
2. **Run Windows Update and the maker's update tool** (Lenovo Vantage, Dell Update, MyASUS, HP Support
   Assistant) until there is nothing left. BIOS and firmware updates are easiest from Windows, and
   some makers offer them nowhere else.
3. **Check the Windows licence** is tied to the device: Settings > System > Activation should say
   "Windows is activated with a digital license" (best: "linked to your Microsoft account"). With that,
   Windows re-activates by itself if you ever reinstall it on this machine. No product key to save.
4. **Make a Windows recovery USB** if you are replacing Windows and might want it back: search for
   "Create a recovery drive", or use Microsoft's Media Creation Tool. It needs a separate 16 GB stick.
5. **BitLocker / Device encryption.** Most new Windows 11 machines encrypt the drive without telling
   you. Look in Settings > Privacy & security > Device encryption (or search "Manage BitLocker").
   - **Save the recovery key first**, whatever you do next. It is at
     `account.microsoft.com/devices/recoverykey`. Write it down or store it in 1Password. Changing
     BIOS settings can make Windows ask for it.
   - Replacing Windows: nothing more to do. The drive is erased.
   - Dual boot, keeping it on: this has worked for shrinking Windows from inside Windows. Expect the
     installer's "alongside" option to be missing, and keep the recovery key at hand.
   - Dual boot, the usual advice: **turn encryption off** and wait for decryption to finish (it can take an hour),
     then shrink Windows, install Linux, and turn it back on later if you want. Suspending is not
     enough when partitions change.
6. **Turn off Fast Startup** (dual boot only): Control Panel > Power Options > "Choose what the power
   buttons do" > "Change settings that are currently unavailable" > untick "Turn on fast startup".
   With it on, Windows leaves its drive half-asleep and Linux can't safely read it.
7. **Secure Boot:** leave it on. Mint boots with Secure Boot enabled. The one catch is NVIDIA: when
   the driver installs, you set a one-time password, and on the next reboot a blue "MOK management"
   screen asks you to "Enroll MOK" and type it. If that goes wrong, turning Secure Boot off in the
   BIOS is the fallback.
8. **Shrink Windows from inside Windows** (dual boot only): right-click Start > Disk Management >
   right-click the big `C:` partition > Shrink Volume. Shrink it down to the Windows size you chose,
   leaving the freed space "Unallocated". If Windows refuses to shrink far enough, turn off
   hibernation (`powercfg /h off` in an Administrator terminal), reboot, and try again.

## 3. Make the USB stick

You need an 8 GB or larger stick. It will be erased.

1. Download the Linux Mint Cinnamon ISO from linuxmint.com. The download page lists a SHA256 sum;
   Rufus can show the file's sum (the "tick" button) so you can compare.
2. Write it with **Rufus** (`.\windows\setup.ps1 -LinuxPrep` installs it) or **balenaEtcher**.
   In Rufus: pick the stick, pick the ISO, leave "GPT" and "UEFI", press Start, and accept
   "Write in ISO Image mode" when asked.
3. Boot from it: hold **Shift** while clicking Restart in Windows > "Use a device" > the USB stick.
   Or press the boot-menu key at power-on: `FILL IN` (commonly F12 on Lenovo and Dell, F9 or Esc on
   HP, F8 or Esc on ASUS, F2 for BIOS setup).
4. Choose "Start Linux Mint". This is the live session: nothing is installed yet. **Test here** that
   Wi-Fi, the screen, sound, the touchpad and the keyboard work. Note anything that doesn't.

**If the installer shows no internal drive:** the BIOS storage mode is set to "RAID", "Intel RST" or
"VMD". Change it to AHCI/NVMe in the BIOS. Replacing Windows: just change it. Dual boot: Windows must
be prepared first or it will not start afterwards (search "switch RST to AHCI without reinstalling";
it is a safe-mode reboot), so do that before changing the setting.

## 4. Install and partition

Double-click "Install Linux Mint". Tick "Install multimedia codecs". Then:

### Replacing Windows

- Choose **"Erase disk and install Linux Mint"**.
- Under Advanced features, encryption ("LUKS") is worth ticking on a laptop: a lost machine can't be
  read. The cost is typing a passphrase at every boot. If you forget it, the data is gone.
- That's all. The installer makes one big partition, which is what you want.

### Dual boot

- If the installer offers **"Install Linux Mint alongside Windows Boot Manager"**, and you already
  shrank Windows in step 2.8, it will use the unallocated space. Check the sizes it shows before
  continuing.
- Otherwise choose "Something else" and, in the free space:
  - create one **ext4** partition using all of it, mount point `/`;
  - select the existing **EFI System Partition** (FAT32, 100 to 300 MB) and set it to "EFI System
    Partition". Do **not** format it: Windows boots from it too;
  - "Device for boot loader installation": the same drive.
- Do not make a separate `/home` or a swap partition. One partition can't have the wrong split.

### Swap

The old laptop uses compressed memory swap (zram) in front of an 8 GB swap file, and that works well.
`linux/setup.sh` sets up the same thing (its `swap` step): zram sized at half the RAM, plus an 8 GB
`/swapfile` if the installer didn't make one. Hibernation is the one thing that needs more: a swap
file at least as big as the RAM. Suspend works without it.

## 5. After the first boot

1. **Update:** open Update Manager and install everything, then reboot.
2. **Drivers:** open Driver Manager. NVIDIA: `FILL IN (if NVIDIA, install the recommended driver here,
   then do the MOK step from 2.7)`. Wi-Fi: `FILL IN (if it didn't work in the live session, connect by
   cable or phone USB tethering first; Driver Manager may offer a driver)`.
3. **Firmware:** in a terminal:
   ```
   sudo fwupdmgr refresh
   sudo fwupdmgr get-updates
   sudo fwupdmgr update
   ```
   Do this on mains power. Not every maker publishes firmware this way; "No updates" is a fine answer.
4. **Dual boot clock fix:** Windows and Linux disagree about the hardware clock, so the time jumps
   when you switch. Fix it once, in Linux: `timedatectl set-local-rtc 1 --adjust-system-clock`.
5. **Timeshift:** set up snapshots, but keep few (for example 2 daily and 1 weekly). They live on the
   same partition and count against your space.
6. **Run the setup script:** see the [README](../README.md), section "Linux setup".

## Questions to answer first

1. What is the exact model of the new machine? (Decides the boot key, firmware tool and known quirks.)
2. Does it have an NVIDIA graphics card?
3. Which Wi-Fi chip does it have?
4. How big is the drive, and how much RAM?
5. Replace Windows, or dual boot? If dual boot: what do you need Windows for, and how much space?
6. Stay on Linux Mint Cinnamon, or try another distro?
7. Disk encryption on Linux (a passphrase at every boot): yes or no?
8. Do you need hibernation, or is suspend enough?
