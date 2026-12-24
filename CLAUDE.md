# You are setting up the owner's new computer

This repo is a kit for moving the owner's setup from their old Linux Mint laptop to this machine.
The owner wants **you** to do the work and to explain each step in plain language as you go. Read
README.md and docs/install-linux.md first. Work out from the environment whether you are on Windows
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
   - Then walk them through the sign-ins it prints: 1Password and its SSH agent, Brave Sync, Slack,
     WhatsApp.
3. **Hotkeys.** Offer to install `windows/browser-keys.ahk` at login (shell:startup).
4. **Linux prep.** Go through section 2 of docs/install-linux.md with them:
   - back up anything on the machine;
   - save the BitLocker recovery key somewhere off this machine, then suspend BitLocker;
   - turn off Fast Startup;
   - shrink the Windows partition for dual boot;
   - make the Mint USB stick with Rufus.

   Default plan: dual boot, with Windows keeping about 150 GB and Linux Mint Cinnamon getting the
   rest. The old laptop gave Linux only 150 GB and was always out of space.
5. Tell them when to reboot into the USB stick and which key opens the boot menu on this model.
   You stop when Windows shuts down. On Linux, Phase B starts in a new Claude session.

## Phase B: on the new Linux install

1. If Claude Code is not installed yet, the owner runs:
   `curl -fsSL https://claude.ai/install.sh | bash`. Then they clone or copy this kit and start
   `claude` in it.
2. Run `linux/setup.sh --list`, then `--dry-run --dev`, then the real run.
   - Use `--bundle <path>` if the owner copied the bundle from the old laptop (made with
     `linux/export-from-old.sh`).
   - Use `--tuner-system` if this is a ThinkPad or another laptop where linux-desktop-tuner's
     root tools apply; its installer detects support by itself.
3. Do section 5 of docs/install-linux.md: drivers (Driver Manager; NVIDIA plus the MOK enrolment if
   needed), `fwupdmgr` firmware updates, and checking that suspend, Wi-Fi, sound, the webcam and
   external monitors work.
4. Run linux-desktop-tuner's health check once (`health-check`) and fix what it flags.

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
