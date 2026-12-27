#!/usr/bin/env bash
# Symlink terminal setup (nvim, tmux, bin) into $HOME using GNU Stow.
# Safe to re-run: existing real files are backed up, existing links are left alone.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(nvim tmux bin delta shell)
TS="$(date +%Y%m%d%H%M%S)"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }

# 1. Ensure stow is installed
if ! command -v stow >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    info "Installing stow via Homebrew"
    brew install stow
  elif command -v apt-get >/dev/null 2>&1; then
    info "Installing stow via apt"
    sudo apt-get install -y stow
  else
    warn "GNU Stow not found. Install it and re-run."
    exit 1
  fi
fi

# 2. Back up real files/dirs that would conflict with the links
# Paths (relative to $HOME) each package will link, e.g. .config/nvim, .tmux.conf, .local/bin/<script>
package_targets() {
  local pkg="$1"
  cd "$DOTFILES/$pkg"
  case "$pkg" in
    nvim) echo ".config/nvim" ;;
    bin)  find .local/bin -type f ! -name .gitkeep ;;
    tmux) echo ".tmux.conf"; echo ".config/tmux-session" ;;
    delta) echo ".config/delta" ;;
    shell) echo ".config/terminal_setup" ;;
    *)    find . -mindepth 1 -maxdepth 1 ! -name '.stow-local-ignore' | sed 's|^\./||' ;;
  esac
}

backup_conflicts() {
  local rel target
  while IFS= read -r rel; do
    target="$HOME/$rel"
    if [[ -e "$target" && ! -L "$target" ]]; then
      info "Backing up $target -> $target.bak.$TS"
      mv "$target" "$target.bak.$TS"
    fi
  done < <(package_targets "$1")
}

mkdir -p "$HOME/.config" "$HOME/.local/bin"

for pkg in "${PACKAGES[@]}"; do
  backup_conflicts "$pkg"
  info "Stowing $pkg"
  stow --dir="$DOTFILES" --target="$HOME" --restow "$pkg"
done

# 3. Make scripts executable
find "$DOTFILES/bin/.local/bin" -type f ! -name .gitkeep -exec chmod +x {} +

# 4. tmux plugin manager, only if the config uses it
if grep -q 'tmux-plugins/tpm' "$DOTFILES/tmux/.tmux.conf" && [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
  info "Installing TPM"
  git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

# 5. Diff viewers
if ! command -v hunk >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    info "Installing Hunk via Homebrew"
    brew install hunk || true
  fi
  if ! command -v hunk >/dev/null 2>&1; then
    warn "Hunk not installed (the default sbs viewer). See https://github.com/modem-dev/hunk#install"
  fi
fi

if ! command -v delta >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    info "Installing delta via Homebrew"
    brew install git-delta || true
  elif command -v apt-get >/dev/null 2>&1; then
    info "Installing delta via apt"
    sudo apt-get install -y git-delta || true
  fi
  if ! command -v delta >/dev/null 2>&1; then
    warn "delta not installed (needed by sbs --delta). Get a binary from https://github.com/dandavison/delta/releases"
  fi
fi

# 6. PATH check
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) warn "~/.local/bin is not on your PATH. Add: export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac

# 7. Load bell without taking over the user's shell configuration.
bell_init='if [ -r "$HOME/.config/terminal_setup/bell.sh" ]; then . "$HOME/.config/terminal_setup/bell.sh"; fi'
case "${SHELL:-}" in
  */bash|bash) rc_file="$HOME/.bashrc" ;;
  */zsh|zsh)   rc_file="${ZDOTDIR:-$HOME}/.zshrc" ;;
  *)           rc_file=""; warn "To enable bell in Bash or Zsh, add: $bell_init" ;;
esac
if [[ -n "$rc_file" ]] && ! grep -Fxq "$bell_init" "$rc_file" 2>/dev/null; then
  info "Enabling bell in $rc_file"
  printf '\n%s\n' "$bell_init" >> "$rc_file"
fi

info "Done. Open nvim to let lazy.nvim install plugins."
