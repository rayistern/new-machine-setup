# new-machine-setup

Moves the "general setup" from the old Linux Mint laptop to a new computer: the same apps, the same
terminal and shell settings, the same desktop shortcuts. Every script can be run again safely.

Sign-ins and browser data are **not** copied. They come back through Brave Sync, 1Password and each
app's own login. No passwords, keys or tokens are in this repo or in the bundle the scripts make.

## Quickest way: let Claude do it

On the new Windows machine, right-click Start > **Terminal** and paste this one line. It works in
Command Prompt, PowerShell or the Win+R box, with no sign-in:

```
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/rayistern/new-machine-setup/main/windows/get.ps1 | iex"
```

It downloads this kit to your user folder and runs `windows/bootstrap.ps1`. You can also copy the
folder over yourself and run `.\windows\bootstrap.ps1` from it.

That installs Git and Claude Code and starts Claude, which follows [CLAUDE.md](CLAUDE.md):

- checks the hardware and installs your apps;
- walks you through the sign-ins;
- prepares the machine for Linux.

Claude also prepares the Linux install from Windows (`windows/prepare-linux.ps1`):
- Fast Startup and BitLocker;
- shrinking Windows;
- downloading and checking Linux Mint;
- writing the USB stick;
- rebooting into it.

You click through the installer, which takes about 10 minutes, with a cheat sheet Claude gives you.
Then, in the new Linux, open Terminal and paste:

```
curl -fsSL https://raw.githubusercontent.com/rayistern/new-machine-setup/main/linux/get.sh | bash
```

Claude takes over again and sets up Linux (CLAUDE.md, Phase B). Claude asks before anything
risky: partitions, BitLocker, the BIOS.

The manual steps below are the same thing done by hand.

| File | Run it on | What it does |
|---|---|---|
| `windows/bootstrap.ps1` | new machine, Windows | Installs Claude Code and hands over to it |
| `windows/hardware-info.ps1` | new machine, Windows | Prints the specs the Linux guide needs |
| `windows/setup.ps1` | new machine, Windows | Installs the apps with winget |
| `windows/prepare-linux.ps1` | new machine, Windows | Fast Startup, BitLocker, shrink, ISO, USB stick, reboot |
| `linux/get.sh` | new machine, fresh Linux | Installs Claude Code and hands over to it |
| `windows/browser-keys.ahk` | new machine, Windows | The browser hotkeys (CapsLock = new tab, and so on) |
| `linux/export-from-old.sh` | old laptop | Packs dotfiles and settings into a bundle, secrets removed |
| `linux/setup.sh` | new machine, Linux | Installs the apps, restores the bundle, installs linux-desktop-tuner |
| `docs/install-linux.md` | read it | How to put Linux Mint on the new machine |
| `docs/windows-preferences.md` | read it | Windows settings to apply, and lessons from last time |

## Step 1: Windows (so the machine is usable today)

1. Get this folder onto the new machine (USB stick is fine).
2. Open **Terminal** (right-click Start > Terminal) in this folder and run:
   ```
   Set-ExecutionPolicy -Scope Process Bypass -Force
   .\windows\setup.ps1 -DryRun
   .\windows\setup.ps1
   ```
   Add `-Dev` for developer tools (GitHub CLI, Cursor, Node, uv, Docker Desktop) and `-LinuxPrep`
   for Rufus.
3. Follow the short list it prints: sign in to 1Password and turn on its SSH agent, enter the Brave
   sync code, sign in to Slack and WhatsApp.

What it installs: Brave, Slack, 1Password, Tabby, Windows Terminal, Git, Firefox, OBS Studio,
Claude Code, AutoHotkey and WhatsApp (in place of ZapZap, which is Linux only).

## Step 2: Pack up the old laptop

On the old laptop:

```
./linux/export-from-old.sh --dry-run
./linux/export-from-old.sh
```

This makes `~/new-machine-bundle/` and `~/new-machine-bundle.tar.gz`. Copy the `.tar.gz` to a USB
stick. Read `REDACTIONS.txt` inside the folder: it lists any value the script removed because it
looked like a secret.

In the bundle: `.bashrc`, `.profile`, `.gitconfig`, `~/.ssh/config` and public keys, the Tabby config
and the `tabby-tmux` helper, the browser-hotkey scripts, Redshift settings, fonts, Claude Code
settings and skills, and the Cinnamon panel, gesture and keyboard settings.

Left out on purpose: SSH private keys, `known_hosts`, shell history, `.env` files, Claude and GitHub
credentials, conversation transcripts, browser profiles.

The bundle still has personal details in it (your git identity, your server's address). Keep it off
GitHub; `.gitignore` here already blocks it.

## Step 3: Install Linux

Follow [docs/install-linux.md](docs/install-linux.md). The short version: answer the questions at
the end of that page, save the BitLocker recovery key, and give Linux the whole drive or nearly all
of it.

## Step 4: Linux setup

On the new machine, in Linux, with this folder and the bundle copied over:

```
./linux/setup.sh --dry-run --bundle ~/new-machine-bundle.tar.gz
./linux/setup.sh --bundle ~/new-machine-bundle.tar.gz
```

Options: `--dev` adds developer tools (GitHub CLI, Docker, Node 20 through nvm, pnpm, uv, rustup,
PostgreSQL client, Cursor). `--only tabby,restore` or `--skip swap` picks steps; `--list` names them.

What it does, in order:

1. **Apps**, each from its official source: Brave (Brave's apt repo), 1Password (its apt repo),
   Slack (Slack's apt repo), Tabby (its apt repo, or the `.deb` from GitHub releases if that fails),
   ZapZap (Flathub), Claude Code (official installer), plus OBS, Redshift, PulseAudio volume control
   and the small tools the hotkey scripts need. Firefox and Timeshift come with Mint.
2. **Swap**: zram plus a swap file, as on the old laptop.
3. **Restore** the bundle. A file that already exists is saved once as `NAME.pre-migration` before
   it is replaced. Paths are adjusted if your user name changed.
4. **Default browser**: Brave.
5. **[linux-desktop-tuner](https://github.com/rayistern/linux-desktop-tuner)**: cloned to
   `~/git/linux-desktop-tuner` and installed. It asks before adding the root-level parts
   (`--system`: fan boost, battery charge limit, power profile). Say yes only once you know the new
   model is supported; each part also checks the hardware itself.

Then follow the list it prints. The important one: open 1Password > Settings > Developer > "Use the
SSH agent". The restored `~/.ssh/config` and Tabby both expect it, and SSH to `YOUR_DROPLET_HOST`
won't work until it is on.

## Not handled automatically

- **EARLY** (time tracker): an AppImage on Linux, a download on Windows. Get it from the vendor.
- **Grok Bot** and **Codex CLI**: install from their own sites and sign in again.
- **Brave web apps** (Gmail, Calendar, Chat, Messages, work apps): reinstall each from the site's
  address bar after Brave Sync finishes.
- **keyd**: only needed for the browser hotkeys in a Wayland session. On the default X11 session
  the hotkeys work without it.
- **Old-laptop fixes** (dock, lid, monitor and headset scripts): saved in the bundle under
  `old-hardware-only/` for reference, not installed.
- **The SSH key file on the old laptop's disk**: not copied. Keys in 1Password come with 1Password.
  If you still rely on the on-disk key anywhere, import it into 1Password first.
