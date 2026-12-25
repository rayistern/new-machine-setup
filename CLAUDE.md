# You are setting up the owner's new computer

This repo is a kit for moving the owner's setup from their old Linux Mint laptop to this machine.
The owner wants **you** to do the work and to explain each step in plain language as you go. Read
README.md and docs/install-linux.md first. If docs/setup-status.md exists, read that too: it is the
owner's private progress page (never committed), and it wins over the steps below. Keep it up to date. Work out from the environment whether you are on Windows
(PowerShell or Git Bash) or on the new Linux install, then follow that phase.

## Phase A: on Windows

1. **Hardware.** Run `windows/hardware-info.ps1`.
   - Fill in every `FILL IN` in docs/install-linux.md from its output and commit the change.
   - Point out the things that matter for Linux: Intel RST/VMD or RAID storage mode, NVIDIA
     graphics, BitLocker on, Fast Startup on, a Wi-Fi chip with weak Linux support.
2. **Apps.** Run `windows/setup.ps1 -DryRun`, show the owner the list, then run it for real. Add
   `-Dev` and `-LinuxPrep` unless they say no.
   - If a winget ID fails (the WhatsApp Store ID is the least certain), look up the right one with
     `winget search` and fix setup.ps1.
   **Sign-ins, in this order:**
   1. 1Password first: the desktop app, its Brave extension, the SSH agent and CLI integration
      (Settings > Developer).
   2. Brave: Sync with a code from another device, then Google in Brave.
   3. Slack.
   4. WhatsApp (QR code from the phone).
   5. GitHub: do it yourself with a token from 1Password, or `gh auth login`.
   6. Claude Code.

   Open each sign-in page or app for the owner and say exactly what to click (usually just
   1Password's autofill). Do any that have a command-line route yourself.
3. **Hotkeys and preferences.** Offer to install `windows/browser-keys.ahk` at login (shell:startup).
   Then follow docs/windows-preferences.md: the owner's settings, startup apps, and what to skip.
4. **Linux install: do it yourself with `windows/prepare-linux.ps1`** (Administrator terminal). The
   default plan is dual boot: Windows keeps 500 GB and Linux Mint Cinnamon gets the rest. The
   old laptop gave Linux only 150 GB and was always out of space.
   1. Run `-Status`. Fix storage mode first if it warns about RST/VMD (docs/install-linux.md,
      section 3).
   2. Run Windows Update and the maker's update tool until nothing is left; BIOS updates are easiest
      from Windows.
   3. `-FastStartupOff`.
   4. BitLocker:
      - have the owner save the recovery key in 1Password (account.microsoft.com/devices/recoverykey);
      - ask whether to keep it on. Windows can shrink C: with it on (`Resize-Partition`; the kit's `-Shrink`
        refuses), but the installer may then need the manual option and Windows may ask for the key once;
      - to turn it off, with their yes, run `-BitLockerOff -Yes` and wait for FullyDecrypted.
   5. With their yes, run `-Shrink 500 -Yes`. If Windows can't shrink that far, try
      `powercfg /h off`, then reboot and retry.
   6. Run `-Download`. It verifies the SHA256 itself.
   7. Have them plug in a USB stick of 8 GB or more and run `-ListUsb`.
      - Read the stick's name and size back to them.
      - With their yes, run `-WriteUsb <n> -Yes`.
      - If it later won't boot, write it with Rufus (`setup.ps1 -LinuxPrep`).
   8. Before rebooting, give them the installer cheat sheet below. Then run `-BootUsb`, which opens
      Windows' "Use a device" menu, and tell them to pick the USB stick.

   **Installer cheat sheet for the owner.** You can't drive the installer, which takes about 10
   minutes of clicks:
   - "Start Linux Mint". In the live desktop, check Wi-Fi, sound and the touchpad, then
     double-click "Install Linux Mint".
   - Language and keyboard: English (US). Tick "Install multimedia codecs".
   - Installation type: **"Install Linux Mint alongside Windows Boot Manager"**. It uses the freed
     space; check that it shows about the size you expect. If that option is missing, use "Something
     else" as described in docs/install-linux.md section 4. With BitLocker on it may well be missing.
     Use only the free space, and never format the EFI partition.
   - Time zone, name, password. Pick a password they will remember; Linux asks for it for admin
     tasks.
   - When it finishes: "Restart Now", remove the stick, and choose Linux Mint in the boot menu.
   - **First thing in Linux:** open Terminal and paste
     `curl -fsSL https://raw.githubusercontent.com/rayistern/new-machine-setup/main/linux/get.sh | bash`.
     That installs Claude Code and continues with Phase B.

## Phase B: on the new Linux install

1. `linux/get.sh` installs git and Claude Code, clones this kit and starts you here. If the
   owner copied the bundle from the old laptop, it is probably in ~/Downloads or on a USB stick;
   ask.
2. Run `linux/setup.sh --list`, then `--dry-run --dev`, then the real run.
   - Use `--bundle <path>` if the owner copied the bundle from the old laptop (made with
     `linux/export-from-old.sh`).
   - Use `--tuner-system` if this is a ThinkPad or another laptop where linux-desktop-tuner's
     root tools apply; its installer detects support by itself.
3. Do section 5 of docs/install-linux.md: drivers (Driver Manager; NVIDIA plus the MOK enrolment if
   needed), `fwupdmgr` firmware updates, and checking that suspend, Wi-Fi, sound, the webcam and
   external monitors work.
4. Apply the wishes at the end of docs/windows-preferences.md (startup apps, F keys, lid, web apps).
5. Run linux-desktop-tuner's health check once (`health-check`) and fix what it flags.

## 1Password: how you may use it

The 1Password CLI (`op`) is installed and connected to the desktop app. You may use **any vault**;
the owner chose full access. 1Password still asks the owner to approve with their fingerprint or
system password.

- **Fetch only the item the current step needs**, found by a specific search (`op item list
  --categories Login | grep -i slack`, then `op item get <id> --fields username,password
  --reveal` piped into the command that needs it). Don't browse or dump vaults. Never touch
  banking, payment or recovery-code items unless the owner asks for that item.
- **Pass secrets straight into commands; never put them in the conversation, a file or git:**
  - `op read "op://<vault>/<item>/<field>" | gh auth login --with-token`;
  - `op run --env-file=.env.tpl -- <command>`;
  - `op inject` for config templates.
- **Never echo, print, log or paste a secret value, even partly.**
- **SSH and git over SSH go through the 1Password SSH agent.**
- **Logins inside apps and web pages** (Slack, Google in Brave, and so on) need typing into a
  window, which you can't do from a terminal. For those, open the app or page and the owner clicks
  1Password's autofill. That is one click each. Do everything that has a command-line route
  yourself.

## Rules

- **Ask for an explicit yes, and say plainly what could be lost, before anything that can destroy
  data or lock the owner out:**
  - shrinking, deleting or formatting partitions;
  - changing BIOS storage mode or Secure Boot;
  - suspending or turning off BitLocker;
  - wiping Windows.
- Never copy, print or commit secrets: passwords, tokens, private keys, the BitLocker recovery key.
  Sign-ins happen in the apps themselves. SSH keys live in 1Password.
- The bundle from the old laptop holds private details (the server address, git identity). Keep
  it out of git; .gitignore already blocks it.
- Never push this repo anywhere without the owner asking.
- Keep explanations short and concrete. The owner is happy for you to make the routine decisions.
