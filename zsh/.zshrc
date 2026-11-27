# NightDots — zsh

# ── History ─────────────────────────────────────────────────
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE INC_APPEND_HISTORY
setopt AUTO_CD INTERACTIVE_COMMENTS

# ── Completion ──────────────────────────────────────────────
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# ── Keys (emacs mode, plus history search on arrows) ────────
bindkey -e
autoload -U up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# ── Environment ─────────────────────────────────────────────
export EDITOR=nvim
export VISUAL=nvim
export PATH="$HOME/.local/bin:$PATH"

# ── Aliases ─────────────────────────────────────────────────
alias ls='eza --icons --group-directories-first'
alias ll='eza -lah --icons --group-directories-first --git'
alias tree='eza --tree --icons'
alias cat='bat --paging=never'
alias v='nvim'
alias g='git'
alias update='paru -Syu'
alias dots='cd ~/NightDots'

# ── Tools ───────────────────────────────────────────────────
command -v fzf      >/dev/null && source <(fzf --zsh)
command -v zoxide   >/dev/null && eval "$(zoxide init zsh --cmd cd)"
# Theme (latte/mocha) is set by `nightdots-theme`
NIGHTDOTS_THEME="$(cat ~/.config/nightdots/theme 2>/dev/null || echo latte)"
export STARSHIP_CONFIG="$HOME/.config/starship/$NIGHTDOTS_THEME.toml"
command -v starship >/dev/null && eval "$(starship init zsh)"

# Plugins (from pacman); syntax highlighting must be last
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Machine-specific additions that shouldn't be in git
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
