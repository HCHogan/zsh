# Vim modal editing on the command line via zsh-vi-mode.
# Sourcing mode runs synchronously (~15ms) so later bindings (atuin/fzf/tv/abbr/Alt+S)
# are never overwritten by zvm's default lazy initialization.

if [[ -r "$ZSH_PLUGIN_DIR/zsh-vi-mode/zsh-vi-mode.plugin.zsh" ]]; then
  ZVM_INIT_MODE=sourcing
  ZVM_CURSOR_STYLE_ENABLED=true
  ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_BEAM
  ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
  ZVM_OPPEND_MODE_CURSOR=$ZVM_CURSOR_UNDERLINE
  # Keep ESC snappy; avoid waiting for multi-key escape sequences in viins.
  ZVM_KEYTIMEOUT=0.2
  ZVM_ESCAPE_KEYTIMEOUT=0.03
  ZVM_LINE_INIT_MODE=$ZVM_MODE_INSERT
  ZVM_SYSTEM_CLIPBOARD_ENABLED=false
  source "$ZSH_PLUGIN_DIR/zsh-vi-mode/zsh-vi-mode.plugin.zsh"
else
  bindkey -v
fi
