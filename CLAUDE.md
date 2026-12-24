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
