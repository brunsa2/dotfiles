#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ─── arguments ────────────────────────────────────────────────────────────────
FONT="JetBrainsMono"   # default Nerd Font; override with --font <name>

while [[ $# -gt 0 ]]; do
  case "$1" in
    --font) FONT="$2"; shift 2 ;;
    --font=*) FONT="${1#--font=}"; shift ;;
    *) echo "Unknown argument: $1"; exit 1 ;;
  esac
done

# ─── colors ───────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()    { echo -e "${GREEN}▸ $*${NC}"; }
warn()    { echo -e "${YELLOW}⚠ $*${NC}"; }
error()   { echo -e "${RED}✗ $*${NC}"; exit 1; }
ok()      { echo -e "${GREEN}✓ $*${NC}"; }

# ─── detect OS ────────────────────────────────────────────────────────────────
OS=""
case "$(uname -s)" in
  Darwin) OS="macos" ;;
  Linux)  OS="linux" ;;
  *)      error "Unsupported OS: $(uname -s)" ;;
esac
info "Detected OS: $OS"

# ─── helpers ──────────────────────────────────────────────────────────────────

command_exists() { command -v "$1" &>/dev/null; }

symlink() {
  local src="$1" dst="$2"
  # Create parent directory if needed
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    ok "Already linked: $dst"
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    warn "Skipping $dst — exists and is not our symlink (back it up and remove it to relink)"
    return
  fi
  ln -s "$src" "$dst"
  ok "Linked: $dst → $src"
}

# ─── install brew (macOS) ─────────────────────────────────────────────────────
install_brew() {
  if command_exists brew; then
    ok "Homebrew already installed"
    return
  fi
  info "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Add brew to PATH for the rest of this script
  if [ -f /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -f /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
  ok "Homebrew installed"
}

# ─── install zsh ──────────────────────────────────────────────────────────────
install_zsh() {
  if command_exists zsh; then
    ok "zsh already installed ($(zsh --version))"
    return
  fi
  info "Installing zsh..."
  case "$OS" in
    macos) brew install zsh ;;
    linux) sudo apt-get install -y zsh ;;
  esac
  ok "zsh installed"
}

# ─── install Oh My Posh ───────────────────────────────────────────────────────
install_omp() {
  if command_exists oh-my-posh; then
    ok "Oh My Posh already installed ($(oh-my-posh --version))"
    return
  fi
  info "Installing Oh My Posh..."
  case "$OS" in
    macos) brew install oh-my-posh ;;
    linux) curl -s https://ohmyposh.dev/install.sh | bash -s ;;
  esac
  ok "Oh My Posh installed"
}

# ─── install zsh plugins ──────────────────────────────────────────────────────
install_zsh_plugins() {
  info "Installing zsh plugins..."
  case "$OS" in
    macos)
      brew install zsh-autosuggestions zsh-syntax-highlighting
      ;;
    linux)
      if ! dpkg -l zsh-autosuggestions &>/dev/null 2>&1; then
        sudo apt-get install -y zsh-autosuggestions zsh-syntax-highlighting
      else
        ok "zsh plugins already installed"
      fi
      ;;
  esac

  # fzf-tab — fuzzy tab completion menu. Not packaged; clone the upstream repo.
  if [ -d "$HOME/.zsh/fzf-tab" ]; then
    ok "fzf-tab already installed"
  else
    info "Installing fzf-tab..."
    git clone --depth=1 https://github.com/Aloxaf/fzf-tab "$HOME/.zsh/fzf-tab"
    ok "fzf-tab installed"
  fi

  ok "zsh plugins installed"
}

# ─── install packages ─────────────────────────────────────────────────────────
install_packages() {
  case "$OS" in
    macos)
      info "Running brew bundle..."
      brew bundle --file="$DOTFILES_DIR/packages/Brewfile"
      ok "Brew packages installed"
      ;;
    linux)
      echo ""
      warn "Install apt packages from packages/apt-packages.txt? (y/n)"
      read -r answer
      if [[ "$answer" =~ ^[Yy]$ ]]; then
        # Strip comments and blank lines
        packages=$(grep -v '^\s*#' "$DOTFILES_DIR/packages/apt-packages.txt" | grep -v '^\s*$' | tr '\n' ' ')
        # shellcheck disable=SC2086
        sudo apt-get install -y $packages
        ok "apt packages installed"
      else
        ok "Skipped apt packages"
      fi
      ;;
  esac
}

# ─── symlink dotfiles ─────────────────────────────────────────────────────────
symlink_dotfiles() {
  info "Symlinking dotfiles..."

  symlink "$DOTFILES_DIR/shell/.zshrc"              "$HOME/.zshrc"
  symlink "$DOTFILES_DIR/shell/.zshenv"             "$HOME/.zshenv"
  symlink "$DOTFILES_DIR/git/.gitconfig"            "$HOME/.gitconfig"
  symlink "$DOTFILES_DIR/git/.gitattributes"        "$HOME/.gitattributes"
  symlink "$DOTFILES_DIR/git/.gitignore"            "$HOME/.gitignore"
  symlink "$DOTFILES_DIR/posh/theme.json"           "$HOME/.config/oh-my-posh/theme.json"
  symlink "$DOTFILES_DIR/vim/.vimrc"                "$HOME/.vimrc"
  symlink "$DOTFILES_DIR/python/.pip/pip.conf"      "$HOME/.pip/pip.conf"
  symlink "$DOTFILES_DIR/ruby/.gemrc"               "$HOME/.gemrc"
  symlink "$DOTFILES_DIR/ruby/.irbrc"               "$HOME/.irbrc"
  symlink "$DOTFILES_DIR/editorconfig/.editorconfig" "$HOME/.editorconfig"
  symlink "$DOTFILES_DIR/btop/btop.conf"            "$HOME/.config/btop/btop.conf"
  for theme in latte frappe macchiato mocha; do
    symlink "$DOTFILES_DIR/btop/themes/catppuccin_${theme}.theme" \
            "$HOME/.config/btop/themes/catppuccin_${theme}.theme"
  done
  symlink "$DOTFILES_DIR/ripgrep/config"            "$HOME/.config/ripgrep/config"
  symlink "$DOTFILES_DIR/glab/config.yml"           "$HOME/.config/glab-cli/config.yml"
  symlink "$DOTFILES_DIR/gh/config.yml"             "$HOME/.config/gh/config.yml"

  # Ghostty terminal config (per-OS canonical path)
  case "$OS" in
    macos) symlink "$DOTFILES_DIR/ghostty/config" "$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty" ;;
    linux) symlink "$DOTFILES_DIR/ghostty/config" "$HOME/.config/ghostty/config" ;;
  esac

  # Executable scripts into ~/.local/bin (for `git branch-graph` etc.)
  symlink "$DOTFILES_DIR/git/git-branch-graph"      "$HOME/.local/bin/git-branch-graph"
  symlink "$DOTFILES_DIR/claude/statusline.sh"      "$HOME/.local/bin/claude-statusline"

  # git-graph custom branching models (per-OS config dir)
  case "$OS" in
    macos) GG_MODELS_DIR="$HOME/Library/Application Support/git-graph/models" ;;
    linux) GG_MODELS_DIR="$HOME/.config/git-graph/models" ;;
  esac
  symlink "$DOTFILES_DIR/git-graph/models/gitlab.toml" "$GG_MODELS_DIR/gitlab.toml"
}

# ─── configure Claude Code ────────────────────────────────────────────────────
# Merges the statusLine key into ~/.claude/settings.json, pointing at the
# symlinked script. Other settings.json fields (plugins, marketplaces, theme)
# remain machine-local — we don't manage the whole file.
configure_claude() {
  local settings="$HOME/.claude/settings.json"
  local cmd="$HOME/.local/bin/claude-statusline"

  if ! command_exists jq; then
    warn "jq not installed — skipping Claude statusLine config (re-run after install_packages)"
    return
  fi

  mkdir -p "$(dirname "$settings")"
  [ -f "$settings" ] || echo '{}' > "$settings"

  local tmp
  tmp="$(mktemp)"
  if jq --arg cmd "$cmd" \
        '.statusLine = {type: "command", command: $cmd}' \
        "$settings" > "$tmp"; then
    mv "$tmp" "$settings"
    ok "Claude statusLine wired → $cmd"
  else
    rm -f "$tmp"
    warn "Failed to update $settings — leaving unchanged"
  fi
}

# ─── set default shell ────────────────────────────────────────────────────────
set_default_shell() {
  ZSH_PATH="$(command -v zsh)"
  if [ "$SHELL" = "$ZSH_PATH" ]; then
    ok "zsh is already the default shell"
    return
  fi
  info "Setting zsh as default shell..."
  # Add to /etc/shells if not already there
  if ! grep -qx "$ZSH_PATH" /etc/shells; then
    echo "$ZSH_PATH" | sudo tee -a /etc/shells
  fi
  chsh -s "$ZSH_PATH"
  ok "Default shell set to $ZSH_PATH (takes effect on next login)"
}

# ─── main ─────────────────────────────────────────────────────────────────────
main() {
  echo ""
  echo "  dotfiles install"
  echo "  ────────────────"
  echo ""

  case "$OS" in
    macos) install_brew ;;
  esac

  install_zsh
  install_omp
  install_zsh_plugins
  symlink_dotfiles
  configure_claude
  bash "$DOTFILES_DIR/fonts/install-fonts.sh" "$FONT"
  install_packages
  set_default_shell

  echo ""
  ok "Done. Open a new terminal (or run: exec zsh) to load everything."
  warn "Don't forget to set your terminal font to '$FONT Nerd Font' in your terminal preferences."
  echo ""
}

main "$@"
