#!/bin/bash
# export-from-old.sh: run on the OLD Linux machine. Gathers dotfiles and app config into a
# folder plus a .tar.gz that you copy to the new machine (USB stick or scp) for setup.sh.
#
#   ./export-from-old.sh [options] [OUT_DIR]      default OUT_DIR: ~/new-machine-bundle
#   options: --dry-run             list what would be copied, write nothing
#            --no-archive          make the folder only, no .tar.gz
#            --with-claude-memory  also copy Claude Code memory notes (never transcripts)
#
# Read-only on this machine apart from OUT_DIR. Safe to re-run: OUT_DIR is rebuilt each time.
# Never copied: SSH private keys, known_hosts, shell history, .env files, credentials and
# token files, browser profiles. Every copied text file is then scanned for secret-looking
# strings; matches are replaced with REDACTED_BY_EXPORT and listed in REDACTIONS.txt.
# The bundle still holds personal details (git identity, server addresses): keep it private.
set -euo pipefail

DRY=0 ARCHIVE=1 MEMORY=0 OUT=""
for a in "$@"; do case $a in
  --dry-run) DRY=1;; --no-archive) ARCHIVE=0;; --with-claude-memory) MEMORY=1;;
  -h|--help) sed -n '2,15p' "$0"; exit 0;;
  -*) echo "unknown option $a" >&2; exit 2;;
  *) OUT=$a;; esac; done
OUT=${OUT:-$HOME/new-machine-bundle}
case $OUT in /*) ;; *) OUT="$PWD/$OUT";; esac
MARK=".new-machine-bundle"
say() { echo "==> $*"; }

case "$OUT" in "$HOME"|/|"$HOME/"|"") echo "refusing to use $OUT as the output folder" >&2; exit 2;; esac
if [ -e "$OUT" ] && [ ! -e "$OUT/$MARK" ] && [ -n "$(ls -A "$OUT" 2>/dev/null)" ]; then
  echo "$OUT exists and was not made by this script; pick another folder." >&2; exit 2
fi
if [ $DRY = 0 ]; then
  rm -rf "$OUT"; mkdir -p "$OUT"; chmod 700 "$OUT"; : > "$OUT/$MARK"
fi

# take REL [SECTION]: copy $HOME/REL into OUT/SECTION/REL (SECTION defaults to "home").
take() {
  local rel=$1 sec=${2:-home} src="$HOME/$1"
  [ -e "$src" ] || return 0
  if [ -L "$src" ]; then echo "    skip (symlink, recreated on the new machine): ~/$rel"; return 0; fi
  echo "    ${sec}/$rel"
  [ $DRY = 1 ] && return 0
  mkdir -p "$OUT/$sec/$(dirname "$rel")"
  cp -a "$src" "$OUT/$sec/$rel"
}

say "dotfiles"
for f in .bashrc .bash_aliases .profile .gitconfig .tmux.conf .inputrc .config/git/config .config/git/ignore; do take "$f"; done
take .ssh/config
for f in "$HOME"/.ssh/*.pub; do [ -e "$f" ] && take ".ssh/$(basename "$f")"; done

say "terminal and helper scripts"
take .config/tabby/config.yaml
take .local/bin/tabby-tmux
take bin/browser-keys
take bin/browser-keys-wayland
take .config/browser-keys
take .config/xremap/config.yml
take .config/redshift/redshift.conf
for f in browser-keys browser-keys-wayland redshift redshift-gtk com.rtosta.zapzap; do
  take ".config/autostart/$f.desktop"; done

say "fonts"
take .local/share/fonts

say "Claude Code settings and skills (no credentials, no transcripts)"
for f in settings.json settings.local.json CLAUDE.md keybindings.json agents commands; do take ".claude/$f"; done
if [ -d "$HOME/.claude/skills" ]; then
  for d in "$HOME"/.claude/skills/*; do
    [ -e "$d" ] || continue
    case $(basename "$d") in synced) continue;; esac   # synced skills come back when you sign in
    take ".claude/skills/$(basename "$d")"
  done
fi
if [ $MEMORY = 1 ]; then
  for d in "$HOME"/.claude/projects/*/memory; do
    [ -d "$d" ] && [ -n "$(ls -A "$d")" ] && take "${d#"$HOME"/}"
  done
fi

say "things tied to the old laptop's hardware (kept for reference, not installed by setup.sh)"
for f in .local/bin/dock-fix .local/bin/dock-watch .local/bin/lid-guard .local/bin/monitor-fixer bin/h340-fix \
         .config/autostart/h340-fix.desktop .config/systemd/user/dock-watch.service \
         .config/systemd/user/lid-guard.service .config/systemd/user/monitor-fixer.service \
         .config/systemd/user/h340-fix.service; do take "$f" old-hardware-only; done

say "Cinnamon and file-manager settings"
if command -v dconf >/dev/null; then
  echo "    dconf/cinnamon.dconf, dconf/nemo.dconf"
  if [ $DRY = 0 ]; then
    mkdir -p "$OUT/dconf"
    # coordinates and window geometry are dropped: location is private, geometry is per-screen
    dconf dump /org/cinnamon/ | grep -v -e 'last-coordinates' > "$OUT/dconf/cinnamon.dconf" || true
    dconf dump /org/nemo/ | awk '/^\[/{keep=($0!="[window-state]")} keep' > "$OUT/dconf/nemo.dconf" || true
  fi
else echo "    dconf not found: skipping"; fi

say "app lists (for reference)"
if [ $DRY = 0 ]; then
  mkdir -p "$OUT/inventory"
  if command -v apt-mark >/dev/null; then
    if [ -r /var/log/installer/initial-status.gz ]; then
      comm -23 <(apt-mark showmanual | sort) \
               <(gzip -dc /var/log/installer/initial-status.gz | sed -n 's/^Package: //p' | sort -u) \
        > "$OUT/inventory/apt-installed-by-hand.txt"
    else apt-mark showmanual | sort > "$OUT/inventory/apt-manual-all.txt"; fi
  fi
  command -v flatpak >/dev/null && flatpak list --app --columns=application > "$OUT/inventory/flatpak.txt" 2>/dev/null || true
  command -v snap >/dev/null && snap list > "$OUT/inventory/snap.txt" 2>/dev/null || true
  ls /opt > "$OUT/inventory/opt.txt" 2>/dev/null || true
fi
echo "    inventory/"

if [ $DRY = 1 ]; then say "dry run: nothing written"; exit 0; fi

say "removing anything that must not travel"
# 1. by name
find "$OUT" -depth \( -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.key' -o -name '*.p12' \
  -o -name '*.pfx' -o -name '*.kdbx' -o -name '.netrc' -o -name '*credentials*' -o -name 'auth.json' \
  -o -name 'hosts.yml' -o -name 'known_hosts*' -o -name '*history*' -o -name '.trash' -o -name '__pycache__' \
  -o -name '*token*' -o \( -name 'id_*' ! -name '*.pub' \) \) -print -exec rm -rf {} + | sed "s#^$OUT/#    dropped: #"
# 2. by content: any file holding a private key block
{ grep -rlIZ -e '-----BEGIN [A-Z ]*PRIVATE KEY' "$OUT" 2>/dev/null || true; } | while IFS= read -r -d '' f; do
  echo "    dropped (private key inside): ${f#"$OUT"/}"; rm -f "$f"; done

say "scanning copied files for secret-looking strings"
python3 - "$OUT" <<'PY'
import os, re, sys
out = sys.argv[1]
R = "REDACTED_BY_EXPORT"
HIGH = [  # well-known token shapes: replace the whole match
    r"sk-ant-[A-Za-z0-9_-]{20,}", r"\bsk-[A-Za-z0-9_-]{20,}", r"\bgh[pousr]_[A-Za-z0-9]{30,}",
    r"\bgithub_pat_[A-Za-z0-9_]{30,}", r"\bxox[abeprs]-[A-Za-z0-9-]{10,}", r"\bAKIA[0-9A-Z]{16}\b",
    r"\bAIza[0-9A-Za-z_-]{35}\b", r"\bglpat-[A-Za-z0-9_-]{20,}", r"\bops_[A-Za-z0-9+/=]{40,}",
    r"\beyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}",
]
KEEP_PREFIX = [  # keep the label, replace the value
    r"(?i)(bearer\s+)[A-Za-z0-9._~+/-]{20,}=*",
    r"(://[^/\s:@]+:)[^/\s:@]+(?=@)",
    r"(?i)((?:api[_-]?key|apikey|access[_-]?key|secret|token|passw(?:or)?d|passphrase|auth[_-]?key)"
    r"[A-Za-z0-9_-]*[\"']?\s*[:=]\s*[\"']?)(?![/~$])[A-Za-z0-9_+/=.\-]{12,}",
]
high = [re.compile(p) for p in HIGH]; keep = [re.compile(p) for p in KEEP_PREFIX]
log, left = [], []
for root, _, files in os.walk(out):
    for name in files:
        p = os.path.join(root, name); rel = os.path.relpath(p, out)
        if os.path.islink(p) or name in ("REDACTIONS.txt",): continue
        raw = open(p, "rb").read()
        if b"\0" in raw[:8192]: continue            # binary (fonts and the like)
        try: text = raw.decode("utf-8")
        except UnicodeDecodeError: continue
        lines = text.split("\n"); changed = False
        for i, line in enumerate(lines):
            new = line
            for rx in high: new = rx.sub(R, new)
            for rx in keep: new = rx.sub(lambda m: m.group(1) + R, new)
            if new != line:
                lines[i] = new; changed = True; log.append(f"{rel}:{i+1}")
        if changed:
            mode = os.stat(p).st_mode
            open(p, "w", encoding="utf-8").write("\n".join(lines)); os.chmod(p, mode)
        for i, line in enumerate(lines):             # verify nothing high-confidence is left
            if any(rx.search(line) for rx in high): left.append(f"{rel}:{i+1}")
with open(os.path.join(out, "REDACTIONS.txt"), "w") as f:
    f.write("Values replaced with REDACTED_BY_EXPORT (file:line). Re-enter them by hand on the new machine.\n")
    f.write("\n".join(log) + ("\n" if log else "(none)\n"))
print(f"    {len(log)} line(s) redacted" + (": " + ", ".join(log) if log else ""))
if left:
    print("    STILL PRESENT after redaction: " + ", ".join(left)); sys.exit(3)
PY

echo "$HOME" > "$OUT/OLD_HOME"
( cd "$OUT" && find . -type f ! -name MANIFEST.txt | sort > MANIFEST.txt )
chmod -R go-rwx "$OUT"

if [ $ARCHIVE = 1 ]; then
  tar -C "$(dirname "$OUT")" -czf "$OUT.tar.gz" "$(basename "$OUT")"
  chmod 600 "$OUT.tar.gz"
  say "archive: $OUT.tar.gz ($(du -h "$OUT.tar.gz" | cut -f1))"
fi
say "bundle: $OUT ($(wc -l < "$OUT/MANIFEST.txt") files)"
cat <<MSG

Copy it to the new machine, for example:
  USB stick:  cp "$OUT.tar.gz" /media/\$USER/YOUR_USB/
  network:    scp "$OUT.tar.gz" YOUR_USER@YOUR_NEW_MACHINE:~/
Then on the new machine:  ./linux/setup.sh --bundle ~/$(basename "$OUT").tar.gz
The bundle holds personal config. Do not put it in a git repo or a public place.
MSG
