fastfetch

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	zsh-autosuggestions
	zsh-interactive-cd
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

alias ls="eza -l"
alias gc="git clone"
alias hr="hyprctl reload"

# CLI tools & e-ink monochrome fzf/bat integration
export BAT_THEME="base16"
export FZF_DEFAULT_OPTS="--color=bg:#0a0a0a,bg+:#222220,fg:#eaeae4,fg+:#eaeae4,hl:#eaeae4,hl+:#eaeae4,info:#8a8a83,prompt:#eaeae4,pointer:#eaeae4,marker:#eaeae4,spinner:#8a8a83,header:#565651,border:#363632,label:#8a8a83 --border=rounded"
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)

# Optional: switch from powerlevel10k to minimal e-ink starship prompt
# command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh


unset ZSH_AUTOSUGGEST_USE_ASYNC
