# ─── completion ───────────────────────────────────────────────────────────────
autoload -Uz compinit && compinit

# Disable zsh's column-style menu; fzf-tab takes over if installed, otherwise
# tab still cycles through matches.
zstyle ':completion:*' menu no
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'      # case-insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# ─── zsh options ──────────────────────────────────────────────────────────────
setopt AUTO_CD                # type a dir to cd into it
setopt EXTENDED_GLOB          # **/*.md and ^pattern globs
setopt INTERACTIVE_COMMENTS   # allow `# comment` at the prompt
setopt NO_BEEP                # silence ambiguous-completion bell
setopt NUMERIC_GLOB_SORT      # sort 1, 2, 10 — not 1, 10, 2

# History
setopt HIST_IGNORE_ALL_DUPS   # purge older duplicates when a new entry matches
setopt HIST_IGNORE_SPACE      # leading space = don't save
setopt HIST_REDUCE_BLANKS     # collapse extra whitespace
setopt HIST_VERIFY            # preview !history expansion before running
setopt INC_APPEND_HISTORY     # write history immediately
setopt SHARE_HISTORY          # share across live sessions
HISTSIZE=10000
SAVEHIST=10000
HISTFILE=~/.zsh_history

# Empty WORDCHARS so / is a word boundary — Alt+Backspace stops at path
# separators instead of nuking the whole path.
WORDCHARS=''

# Hide the inverted `%` zsh shows when output lacks a trailing newline
PROMPT_EOL_MARK=''

# ─── key bindings ─────────────────────────────────────────────────────────────
# Prefix-filtered history: type "git" then ↑ to cycle only git commands
autoload -U up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# Home / End — multiple sequences for macOS Terminal, iTerm2, tmux
bindkey '^[[H'  beginning-of-line
bindkey '^[[F'  end-of-line
bindkey '^[OH'  beginning-of-line
bindkey '^[OF'  end-of-line
bindkey '^A'    beginning-of-line
bindkey '^E'    end-of-line

# Word jump with Option/Alt + arrow
bindkey '^[[1;3D' backward-word               # Alt+← (CSI)
bindkey '^[[1;3C' forward-word                # Alt+→
bindkey '^[b'     backward-word               # macOS ESC+b
bindkey '^[f'     forward-word                # macOS ESC+f

# Delete-word with Ctrl+W and Alt+Backspace
bindkey '^W'   backward-kill-word
bindkey '^[^?' backward-kill-word

# ─── plugins (order matters: autosuggestions → fzf-tab → fzf, syntax LAST) ───

# zsh-autosuggestions: ghost-text from history (→ to accept)
if [[ "$OSTYPE" == "darwin"* ]]; then
  ZSH_AUTOSUGGESTIONS="$(brew --prefix 2>/dev/null)/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
else
  ZSH_AUTOSUGGESTIONS="/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi
[ -f "$ZSH_AUTOSUGGESTIONS" ] && source "$ZSH_AUTOSUGGESTIONS"

# fzf-tab: fuzzy-filter the tab completion menu (must be after compinit)
[ -f ~/.zsh/fzf-tab/fzf-tab.plugin.zsh ] && source ~/.zsh/fzf-tab/fzf-tab.plugin.zsh

# fzf: Ctrl-R fuzzy history, Ctrl-T file picker, Alt-C cd into subdirs
command -v fzf &>/dev/null && eval "$(fzf --zsh 2>/dev/null)"

# direnv: per-directory .envrc hooks
command -v direnv &>/dev/null && eval "$(direnv hook zsh)"

# ─── prompt ───────────────────────────────────────────────────────────────────
# Oh My Posh — theme symlinked by install.sh to a stable XDG location
if command -v oh-my-posh &>/dev/null; then
  eval "$(oh-my-posh init zsh --config ~/.config/oh-my-posh/theme.json)"
fi

# ─── version managers ─────────────────────────────────────────────────────────
if [ -d "$HOME/.pyenv" ]; then
  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  eval "$(pyenv init -)"
fi

if [ -d "$HOME/.rbenv" ]; then
  export PATH="$HOME/.rbenv/bin:$PATH"
  eval "$(rbenv init - zsh)"
fi

# ─── aliases ──────────────────────────────────────────────────────────────────
alias g='git'
alias gs='git s'
alias gsh='git show --quiet'

alias ..='cd ..'
alias ...='cd ../..'

# Prefer eza (modern ls) when available, else fall back to native ls
if command -v eza &>/dev/null; then
  alias ls='eza --group-directories-first'
  alias ll='eza --long --header --group-directories-first --git'
  alias la='eza --long --header --group-directories-first --git --all'
  alias lt='eza --tree --level=2'
else
  alias ll='ls -lah'
  alias la='ls -A'
  if [[ "$OSTYPE" == "darwin"* ]]; then
    alias ls='ls -G'
  else
    alias ls='ls --color=auto'
  fi
fi

# ─── local overrides (machine-specific, not committed) ────────────────────────
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# ─── syntax highlighting (MUST be last — it hooks every ZLE keypress) ────────
if [[ "$OSTYPE" == "darwin"* ]]; then
  ZSH_SYNTAX="$(brew --prefix 2>/dev/null)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
else
  ZSH_SYNTAX="/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
[ -f "$ZSH_SYNTAX" ] && source "$ZSH_SYNTAX"
