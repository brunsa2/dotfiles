#!/usr/bin/env bash
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
ok()    { echo -e "${GREEN}✓ $*${NC}"; }
info()  { echo -e "${GREEN}▸ $*${NC}"; }
warn()  { echo -e "${YELLOW}⚠ $*${NC}"; }
error() { echo -e "${RED}✗ $*${NC}"; exit 1; }

# ─── font registry ────────────────────────────────────────────────────────────
# Format: "key|brew_cask|nerd_fonts_zip|fc_list_search_string"
FONTS=(
  "JetBrainsMono|font-jetbrains-mono-nerd-font|JetBrainsMono|JetBrainsMono Nerd Font"
  "Meslo|font-meslo-lg-nerd-font|Meslo|MesloLGS NF"
  "FiraCode|font-fira-code-nerd-font|FiraCode|FiraCode Nerd Font"
  "Hack|font-hack-nerd-font|Hack|Hack Nerd Font"
  "CascadiaCode|font-cascadia-code-nerd-font|CascadiaCode|CaskaydiaCove Nerd Font"
  "Inconsolata|font-inconsolata-nerd-font|Inconsolata|Inconsolata Nerd Font"
  "SourceCodePro|font-sauce-code-pro-nerd-font|SourceCodePro|SauceCodePro Nerd Font"
  "UbuntuMono|font-ubuntu-mono-nerd-font|UbuntuMono|UbuntuMono Nerd Font"
)

DEFAULT_FONT="JetBrainsMono"
FONT="${1:-$DEFAULT_FONT}"

# ─── look up font in registry ─────────────────────────────────────────────────
BREW_CASK=""
ZIP_NAME=""
FC_SEARCH=""

for entry in "${FONTS[@]}"; do
  IFS='|' read -r key cask zip fc <<< "$entry"
  if [[ "$key" == "$FONT" ]]; then
    BREW_CASK="$cask"
    ZIP_NAME="$zip"
    FC_SEARCH="$fc"
    break
  fi
done

if [[ -z "$BREW_CASK" ]]; then
  error "Unknown font: '$FONT'

Available fonts:"
  for entry in "${FONTS[@]}"; do
    IFS='|' read -r key _ _ fc <<< "$entry"
    echo "  $key  ($fc)"
  done
  exit 1
fi

info "Font: $FC_SEARCH"

# ─── macOS ────────────────────────────────────────────────────────────────────
install_macos() {
  if brew list --cask "$BREW_CASK" &>/dev/null 2>&1; then
    ok "$FC_SEARCH already installed"
    return
  fi
  info "Installing $FC_SEARCH via Homebrew..."
  brew install --cask "$BREW_CASK"
  ok "$FC_SEARCH installed"
}

# ─── linux ────────────────────────────────────────────────────────────────────
install_linux() {
  FONT_DIR="$HOME/.local/share/fonts"

  if fc-list | grep -qi "$FC_SEARCH"; then
    ok "$FC_SEARCH already installed"
    return
  fi

  info "Downloading $FC_SEARCH from Nerd Fonts..."
  TMP_DIR=$(mktemp -d)
  trap 'rm -rf "$TMP_DIR"' EXIT

  ZIP_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${ZIP_NAME}.zip"
  curl -fsSL --progress-bar "$ZIP_URL" -o "$TMP_DIR/${ZIP_NAME}.zip"

  info "Extracting..."
  mkdir -p "$FONT_DIR"
  unzip -q "$TMP_DIR/${ZIP_NAME}.zip" -d "$TMP_DIR/extracted"

  # Copy only the fonts we want — skip Windows-specific variants
  find "$TMP_DIR/extracted" -name "*.ttf" -o -name "*.otf" | \
    grep -iv "windows" | \
    while read -r f; do
      cp "$f" "$FONT_DIR/"
    done

  info "Refreshing font cache..."
  fc-cache -fv "$FONT_DIR" >/dev/null
  ok "$FC_SEARCH installed to $FONT_DIR"
}

# ─── run ──────────────────────────────────────────────────────────────────────
case "$(uname -s)" in
  Darwin) install_macos ;;
  Linux)  install_linux ;;
  *)      warn "Unknown OS — skipping font install" ;;
esac

echo ""
warn "ACTION REQUIRED: Set your terminal font to '$FC_SEARCH' in your terminal preferences."
warn "  Terminal.app:  Preferences → Profiles → Text → Font"
warn "  iTerm2:        Preferences → Profiles → Text → Font"
warn "  Ghostty:       font-family = $FC_SEARCH  (in ~/.config/ghostty/config)"
warn "  Alacritty:     family: \"$FC_SEARCH\"  (in alacritty.toml)"
warn "  GNOME Terminal: Preferences → Profile → Custom font"
echo ""
