# .zshenv — loaded for ALL zsh sessions (login, interactive, scripts)
# Keep this minimal. Only put things that every zsh process needs.

# Editor
export EDITOR=vim
export VISUAL=vim

# Ensure ~/bin and ~/.local/bin are in PATH (for local scripts, including dotfiles-installed)
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"

# ripgrep — point to managed config
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/config"
