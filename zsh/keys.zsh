bindkey -v

autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

() {
  local map
  for map in viins vicmd; do
    # Arrows search for commands that start with what's typed. Terminals send
    # either of two codes for each arrow.
    bindkey -M $map '^[[A' up-line-or-beginning-search
    bindkey -M $map '^[OA' up-line-or-beginning-search
    bindkey -M $map '^[[B' down-line-or-beginning-search
    bindkey -M $map '^[OB' down-line-or-beginning-search
    # tools.zsh replaces this when fzf is installed.
    bindkey -M $map '^R' history-incremental-search-backward
    bindkey -M $map '^[[3~' delete-char
  done
}

bindkey '^?' backward-delete-char
bindkey '^[^[[D' backward-word
bindkey '^[^[[C' forward-word
bindkey '^[[5D' beginning-of-line
bindkey '^[[5C' end-of-line

# Edit the current command in $EDITOR.
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line
