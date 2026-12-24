#!/bin/bash
# setup.sh: set up a fresh Linux Mint / Ubuntu machine with the usual apps and settings.
#
#   ./linux/setup.sh [options]
#   options: --bundle PATH    restore dotfiles and settings from the folder or .tar.gz made by
#                             export-from-old.sh (without it, apps are installed, nothing restored)
#            --dev            also install developer tools (gh, Docker, Node via nvm, pnpm, uv,
#                             rustup, PostgreSQL client, Cursor)
#            --dry-run        print what would be done, change nothing
#            --only A,B       run only these steps        --skip A,B   leave these steps out
#            --tuner-system   pass --system to linux-desktop-tuner without asking
#            --list           show the step names and exit
#
# Safe to re-run: every step first checks whether its work is already done. A step that fails
# is reported at the end and does not stop the others. Run as your normal user (it uses sudo).
set -euo pipefail

DRY=0 DEV=0 BUNDLE="" ONLY="" SKIP="" TUNER_SYSTEM=ask
STEPS="base brave onepassword slack tabby zapzap claude extras dev swap restore defaults tuner"
while [ $# -gt 0 ]; do case $1 in
  --dry-run) DRY=1;; --dev) DEV=1;; --tuner-system) TUNER_SYSTEM=yes;;
  --bundle) BUNDLE=${2:?--bundle needs a path}; shift;; --bundle=*) BUNDLE=${1#*=};;
  --only) ONLY=${2:?}; shift;; --only=*) ONLY=${1#*=};;
  --skip) SKIP=${2:?}; shift;; --skip=*) SKIP=${1#*=};;
  --list) echo "$STEPS" | tr ' ' '\n'; exit 0;;
  -h|--help) sed -n '2,15p' "$0"; exit 0;;
  *) echo "unknown option $1 (try --help)" >&2; exit 2;; esac; shift; done

say()  { echo; echo "==> $*"; }
note() { echo "    $*"; }
run()  { if [ $DRY = 1 ]; then echo "    + $*"; else "$@"; fi; }
have() { command -v "$1" >/dev/null 2>&1; }
installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
apt_install() {
  local want=() p
  for p in "$@"; do installed "$p" || want+=("$p"); done
  [ ${#want[@]} -eq 0 ] && { note "already installed: $*"; return 0; }
  run sudo apt-get install -y "${want[@]}"
}
apt_update() { run sudo apt-get update || note "apt update reported errors (continuing)"; }
# write_root FILE: write stdin to a root-owned file
write_root() { if [ $DRY = 1 ]; then echo "    + write $1"; cat >/dev/null; else sudo tee "$1" >/dev/null; fi; }
# fetch_key URL DEST [dearmor]: download an apt signing key
fetch_key() {
  [ -s "$2" ] && return 0
  if [ $DRY = 1 ]; then echo "    + fetch $1 -> $2"; return 0; fi
  local tmp; tmp=$(mktemp)
  curl -fsSL "$1" -o "$tmp"
  if [ "${3:-}" = dearmor ]; then sudo gpg --dearmor --yes -o "$2" "$tmp"; else sudo install -m 644 "$tmp" "$2"; fi
  sudo chmod 644 "$2"; rm -f "$tmp"
}

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo." >&2; exit 2; }
have apt-get || { echo "This script is for Linux Mint / Ubuntu (apt not found)." >&2; exit 2; }
. /etc/os-release
CODENAME=${UBUNTU_CODENAME:-${VERSION_CODENAME:-noble}}     # Mint reports its Ubuntu base here
ARCH=$(dpkg --print-architecture)
[ "$ARCH" = amd64 ] || echo "WARNING: this kit was written for amd64; on $ARCH some apps (Slack, 1Password) may not install."
STATE="$HOME/.local/state/new-machine-setup"; STAMP=$(date +%Y%m%d-%H%M%S)

# ---------------------------------------------------------------- app steps
step_base() {
  apt_update
  apt_install curl ca-certificates gnupg git autossh flatpak
  if [ "${ID:-}" = linuxmint ]; then apt_install firefox timeshift
  else note "not Mint: Firefox and Timeshift are left to your distro's own packaging"; fi
}

step_brave() {    # official apt repo: https://brave.com/linux/
  if ! installed brave-browser; then
    fetch_key https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg \
              /usr/share/keyrings/brave-browser-archive-keyring.gpg
    [ -e /etc/apt/sources.list.d/brave-browser-release.sources ] || \
      run sudo curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources \
        https://brave-browser-apt-release.s3.brave.com/brave-browser.sources
    apt_update
  fi
  apt_install brave-browser
}

step_onepassword() {    # official apt repo: https://support.1password.com/install-linux/
  if ! installed 1password; then
    fetch_key https://downloads.1password.com/linux/keys/1password.asc \
              /usr/share/keyrings/1password-archive-keyring.gpg dearmor
    [ -e /etc/apt/sources.list.d/1password.list ] || [ -e /etc/apt/sources.list.d/1password.sources ] || \
      echo "deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main" \
        | write_root /etc/apt/sources.list.d/1password.list
    run sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22 /usr/share/debsig/keyrings/AC2D62742012EA22
    [ -s /etc/debsig/policies/AC2D62742012EA22/1password.pol ] || \
      run sudo curl -fsSLo /etc/debsig/policies/AC2D62742012EA22/1password.pol \
        https://downloads.1password.com/linux/debian/debsig/1password.pol
    fetch_key https://downloads.1password.com/linux/keys/1password.asc \
              /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg dearmor
    apt_update
  fi
  apt_install 1password 1password-cli   # the CLI (op) lets Claude fetch secrets with your approval
}

step_slack() {    # Slack's own apt repo (the one its .deb configures)
  if ! installed slack-desktop; then
    fetch_key https://packagecloud.io/slacktechnologies/slack/gpgkey /etc/apt/trusted.gpg.d/slack-desktop.gpg dearmor
    [ -e /etc/apt/sources.list.d/slack.list ] || \
      echo "deb https://packagecloud.io/slacktechnologies/slack/debian/ jessie main" | write_root /etc/apt/sources.list.d/slack.list
    apt_update
  fi
  apt_install slack-desktop || {
    note "Slack's repo did not work. Download the .deb from https://slack.com/downloads/linux and run: sudo apt install ./slack-desktop-*.deb"
    return 1; }
}

step_tabby() {    # Tabby's apt repo (auto-updates); falls back to the .deb from GitHub releases
  installed tabby-terminal && { note "already installed: tabby-terminal"; return 0; }
  if curl -fsSLI "https://packagecloud.io/eugeny/tabby/ubuntu/dists/$CODENAME/Release" >/dev/null 2>&1; then
    fetch_key https://packagecloud.io/eugeny/tabby/gpgkey /usr/share/keyrings/tabby.gpg dearmor
    [ -e /etc/apt/sources.list.d/tabby.list ] || \
      echo "deb [signed-by=/usr/share/keyrings/tabby.gpg] https://packagecloud.io/eugeny/tabby/ubuntu $CODENAME main" \
        | write_root /etc/apt/sources.list.d/tabby.list
    apt_update
    apt_install tabby-terminal && return 0
    note "apt repo install failed; trying the GitHub release"
  fi
  local suffix=x64 url deb
  [ "$ARCH" = arm64 ] && suffix=arm64
  url=$(curl -fsSL https://api.github.com/repos/Eugeny/tabby/releases/latest \
        | grep -o "https://[^\"]*linux-$suffix\.deb" | head -1)
  [ -n "$url" ] || { note "could not find a Tabby .deb; see https://github.com/Eugeny/tabby/releases"; return 1; }
  deb="/tmp/$(basename "$url")"
  run curl -fsSL "$url" -o "$deb"
  run sudo apt-get install -y "$deb"
}

step_zapzap() {    # WhatsApp client, from Flathub
  have flatpak || apt_install flatpak
  if have flatpak && flatpak info com.rtosta.zapzap >/dev/null 2>&1; then note "already installed: ZapZap"; return 0; fi
  run sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  run sudo flatpak install -y --noninteractive flathub com.rtosta.zapzap
}

step_claude() {    # official installer: https://claude.com/claude-code
  if have claude || [ -x "$HOME/.local/bin/claude" ]; then note "already installed: Claude Code"; return 0; fi
  if [ $DRY = 1 ]; then echo "    + curl -fsSL https://claude.ai/install.sh | bash"; return 0; fi
  curl -fsSL https://claude.ai/install.sh | bash
}

step_extras() {    # small things from the old machine
  apt_install obs-studio pavucontrol redshift redshift-gtk xbindkeys xdotool x11-xserver-utils x11-utils \
              fonts-inter qpdf sox
}

step_dev() {
  [ $DEV = 1 ] || { note "skipped (add --dev to install developer tools)"; return 0; }
  apt_install gh docker.io docker-compose-v2 postgresql-client rustup fonttools build-essential
  if ! id -nG "$USER" | grep -qw docker; then
    run sudo usermod -aG docker "$USER"; note "log out and in again before using docker without sudo"
  fi
  if [ ! -s "$HOME/.nvm/nvm.sh" ]; then
    if [ $DRY = 1 ]; then echo "    + install nvm v0.40.1, Node 20, pnpm"; else
      # PROFILE=/dev/null: do not edit .bashrc here; the restored one already loads nvm
      curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | PROFILE=/dev/null bash
    fi
  else note "already installed: nvm"; fi
  if [ $DRY = 0 ] && [ -s "$HOME/.nvm/nvm.sh" ]; then
    ( set +eu; export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh"
      nvm ls 20 >/dev/null 2>&1 || nvm install 20
      have pnpm || { corepack enable && corepack prepare pnpm@latest --activate; } )
  fi
  if have uv || [ -x "$HOME/.local/bin/uv" ]; then note "already installed: uv"
  elif [ $DRY = 1 ]; then echo "    + curl -LsSf https://astral.sh/uv/install.sh | sh"
  else curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh; fi
  if ! installed cursor; then    # Cursor's own apt repo (the one its .deb configures)
    fetch_key https://downloads.cursor.com/keys/anysphere.asc /etc/apt/trusted.gpg.d/anysphere.gpg dearmor
    [ -e /etc/apt/sources.list.d/cursor.list ] || \
      echo "deb [arch=amd64,arm64] https://downloads.cursor.com/aptrepo stable main" | write_root /etc/apt/sources.list.d/cursor.list
    apt_update
  fi
  apt_install cursor
}

step_swap() {    # compressed RAM swap (zram) in front of a disk swap file, as on the old machine
  apt_install zram-tools
  if grep -qsE '^(ALGO|SIZE|PERCENT)=' /etc/default/zramswap; then note "zram already configured"
  else
    printf '%s\n' '# new-machine-setup' 'ALGO=zstd' 'PERCENT=50' 'PRIORITY=100' | write_root /etc/default/zramswap
    run sudo systemctl restart zramswap.service
  fi
  if grep -rqs 'vm.swappiness' /etc/sysctl.d /etc/sysctl.conf; then note "swappiness already set"
  else
    echo 'vm.swappiness=100' | write_root /etc/sysctl.d/99-zram-swappiness.conf
    run sudo sysctl -q --system
  fi
  if [ -n "$(swapon --show=NAME --noheadings | grep -v zram || true)" ]; then
    note "disk swap already present"
  elif [ -e /swapfile ]; then note "/swapfile exists but is not active; left alone"
  elif [ "$(findmnt -no FSTYPE /)" != ext4 ]; then note "root is not ext4: make a swap file by hand if you want one"
  elif [ "$(df --output=avail -BG / | tail -1 | tr -dc 0-9)" -lt 40 ]; then note "under 40 GB free: not creating a swap file"
  else
    run sudo fallocate -l 8G /swapfile; run sudo chmod 600 /swapfile
    run sudo mkswap /swapfile; run sudo swapon /swapfile
    grep -qs '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' | { if [ $DRY = 1 ]; then cat >/dev/null; echo "    + add /swapfile to /etc/fstab"; else sudo tee -a /etc/fstab >/dev/null; fi; }
  fi
}

# ---------------------------------------------------------------- restore
B=""    # resolved bundle folder
open_bundle() {
  [ -n "$BUNDLE" ] || return 1
  if [ -d "$BUNDLE" ]; then B=$BUNDLE
  elif [ -f "$BUNDLE" ]; then
    B=$(mktemp -d); tar -xzf "$BUNDLE" -C "$B" --no-same-owner
    B=$(dirname "$(find "$B" -maxdepth 2 -name .new-machine-bundle | head -1)")
  else echo "bundle not found: $BUNDLE" >&2; return 1; fi
  [ -e "$B/.new-machine-bundle" ] || { echo "$BUNDLE was not made by export-from-old.sh" >&2; return 1; }
}

# put SRC DEST: copy one file, keeping a single backup of whatever was there before
put() {
  local src=$1 dst=$2
  if [ -e "$dst" ] && cmp -s "$src" "$dst"; then return 0; fi
  echo "    restore ${dst/#$HOME/\~}"
  [ $DRY = 1 ] && return 0
  mkdir -p "$(dirname "$dst")"
  [ -e "$dst" ] && [ ! -e "$dst.pre-migration" ] && cp -a "$dst" "$dst.pre-migration"
  cp -a "$src" "$dst"
}

step_restore() {
  [ -n "$BUNDLE" ] || { note "skipped (no --bundle given)"; return 0; }
  open_bundle
  local old_home; old_home=$(cat "$B/OLD_HOME" 2>/dev/null || echo "$HOME")
  local work; work=$(mktemp -d); cp -a "$B/home/." "$work/"
  # paths inside configs point at the old home folder: retarget them if the user name changed
  if [ "$old_home" != "$HOME" ]; then
    grep -rlIF "$old_home" "$work" 2>/dev/null | while IFS= read -r f; do sed -i "s#$old_home#$HOME#g" "$f"; done || true
  fi
  ( cd "$work" && find . -type f | sed 's#^\./##' ) | while IFS= read -r rel; do
    case $rel in
      .claude/skills/*|.claude/agents/*|.claude/commands/*|.claude/projects/*) [ -e "$HOME/$rel" ] && continue;;  # never overwrite newer work
    esac
    put "$work/$rel" "$HOME/$rel"
  done
  if [ $DRY = 0 ]; then
    [ -d "$HOME/.ssh" ] && { chmod 700 "$HOME/.ssh"; chmod 600 "$HOME/.ssh/config" 2>/dev/null || true; }
    for f in "$HOME/bin/browser-keys" "$HOME/bin/browser-keys-wayland" "$HOME/.local/bin/tabby-tmux"; do
      [ -e "$f" ] && chmod +x "$f"; done
    [ -d "$HOME/.local/share/fonts" ] && have fc-cache && fc-cache -f >/dev/null
  fi
  if have dconf && have cinnamon && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    local d
    for d in cinnamon nemo; do
      [ -s "$B/dconf/$d.dconf" ] || continue
      if [ -e "$STATE/dconf-$d.loaded" ] && cmp -s "$B/dconf/$d.dconf" "$STATE/dconf-$d.loaded"; then
        note "$d settings already loaded"; continue; fi
      echo "    load $d settings (previous ones saved in $STATE)"
      [ $DRY = 1 ] && continue
      mkdir -p "$STATE"
      dconf dump "/org/$d/" > "$STATE/dconf-$d.before-$STAMP"
      dconf load "/org/$d/" < "$B/dconf/$d.dconf"
      cp "$B/dconf/$d.dconf" "$STATE/dconf-$d.loaded"
    done
  else note "Cinnamon desktop session not found: desktop settings not loaded (run this step again from the desktop)"; fi
  if grep -rlIs REDACTED_BY_EXPORT "$work" >/dev/null 2>&1; then
    note "these restored files had a secret removed; put the value back by hand:"
    grep -rlI REDACTED_BY_EXPORT "$work" | sed "s#^$work/#      ~/#"
  fi
  rm -rf "$work"
}

step_defaults() {
  have brave-browser && have xdg-settings || { note "Brave not installed: default browser unchanged"; return 0; }
  [ "$(xdg-settings get default-web-browser 2>/dev/null)" = brave-browser.desktop ] && { note "Brave is already the default browser"; return 0; }
  run xdg-settings set default-web-browser brave-browser.desktop
}

step_tuner() {    # https://github.com/rayistern/linux-desktop-tuner
  local dir="$HOME/git/linux-desktop-tuner" args=()
  if [ -d "$dir/.git" ]; then run git -C "$dir" pull --ff-only || note "could not update $dir (continuing with what is there)"
  else run mkdir -p "$HOME/git"; run git clone https://github.com/rayistern/linux-desktop-tuner "$dir"; fi
  have claude || [ -x "$HOME/.local/bin/claude" ] || args+=(--no-ai)
  if [ "$TUNER_SYSTEM" = ask ] && [ -t 0 ] && [ $DRY = 0 ]; then
    echo "    linux-desktop-tuner can also install root-level parts (fan boost on ThinkPads, battery"
    echo "    charge limit, power profile on AC). Each is only installed if this hardware supports it."
    read -r -p "    Install those too? Say yes only if you have checked this model is supported [y/N] " a
    case $a in y|Y|yes) TUNER_SYSTEM=yes;; esac
  fi
  [ "$TUNER_SYSTEM" = yes ] && args+=(--system)
  [ $DRY = 1 ] && { echo "    + (cd $dir && ./install.sh ${args[*]:-})"; return 0; }
  ( cd "$dir" && ./install.sh "${args[@]}" )
  if [ -d "$dir/skills/optimize-linux-computer" ] && [ ! -e "$HOME/.claude/skills/optimize-linux-computer" ]; then
    mkdir -p "$HOME/.claude/skills"; ln -s "$dir/skills/optimize-linux-computer" "$HOME/.claude/skills/optimize-linux-computer"
  fi
}

# ---------------------------------------------------------------- run
wanted() {
  [ -n "$ONLY" ] && { case ",$ONLY," in *",$1,"*) return 0;; *) return 1;; esac; }
  case ",$SKIP," in *",$1,"*) return 1;; esac; return 0
}
for s in ${ONLY//,/ } ${SKIP//,/ }; do
  case " $STEPS " in *" $s "*) ;; *) echo "unknown step: $s (see --list)" >&2; exit 2;; esac; done

[ $DRY = 1 ] && echo "DRY RUN: nothing will be changed."
NEED_SUDO=0
for s in $STEPS; do wanted "$s" && case $s in restore|defaults) ;; *) NEED_SUDO=1;; esac; done
[ $DRY = 1 ] || [ $NEED_SUDO = 0 ] || sudo -v
FAILED=""
for s in $STEPS; do
  wanted "$s" || continue
  say "$s"
  set +e; ( set -e; "step_$s" ); rc=$?; set -e
  [ $rc -eq 0 ] || { echo "    FAILED: $s (exit $rc)"; FAILED="$FAILED $s"; }
done

cat <<'MSG'

==> Things only you can do (sign-ins are not copied on purpose)
  1. 1Password: open it, sign in, then Settings > Developer > "Use the SSH agent".
     ~/.ssh/config already points at ~/.1password/agent.sock, and so does Tabby.
     Test: ssh -T git@github.com   and   ssh YOUR_DROPLET_HOST
  2. Brave: Settings > Sync > "I have a sync code" (get the code from Brave on the old machine).
     Then reinstall your web apps (Gmail, Calendar, Chat, Messages, work apps) from each site's
     address bar "Install" button.
  3. Slack: sign in to each workspace. ZapZap: link with your phone (QR code).
  4. Claude Code: run `claude` and sign in. With --dev: `gh auth login`.
  5. Tabby: open it once; the droplet profile and the tmux helper should be there.
  6. Timeshift: open it and set up snapshots (keep few; they fill the disk).
  7. Not installed by this script: EARLY (AppImage from the vendor's site), Grok Bot, Codex CLI.
     For the browser hotkeys under Wayland you also need keyd (built from source on the old machine).
MSG
if [ -n "$FAILED" ]; then echo; echo "Steps that failed:$FAILED   (fix the cause and run again: --only ${FAILED// /,})" | sed 's/--only ,/--only /'; exit 1; fi
echo; echo "All done. Log out and back in so new groups, fonts and autostart entries take effect."
