#!/bin/bash
# get.sh: first command on the fresh Linux install. Installs git and Claude Code, gets this kit and
# hands over to Claude, which follows CLAUDE.md (Phase B).
#   curl -fsSL https://raw.githubusercontent.com/rayistern/new-machine-setup/main/linux/get.sh | bash
set -e
command -v git >/dev/null || sudo apt-get install -y git
DEST="$HOME/git/new-machine-setup"
if [ -d "$DEST/.git" ]; then git -C "$DEST" pull -q; else mkdir -p "$HOME/git"; git clone -q https://github.com/rayistern/new-machine-setup "$DEST"; fi
command -v claude >/dev/null || [ -x "$HOME/.local/bin/claude" ] || curl -fsSL https://claude.ai/install.sh | bash
export PATH="$HOME/.local/bin:$PATH"
cd "$DEST"
# stdin is the curl pipe; give Claude the terminal
exec claude "Set up this new Linux install by following CLAUDE.md, Phase B." < /dev/tty
