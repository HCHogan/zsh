# Terminal integrations (Ghostty, Rex) and directory-change hook.

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _auto_eza_ls

# Ghostty shell integration (runtime detection via GHOSTTY_RESOURCES_DIR).
if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" && -r "$GHOSTTY_RESOURCES_DIR/shell-integration/zsh/ghostty-integration" ]]; then
  source "$GHOSTTY_RESOURCES_DIR/shell-integration/zsh/ghostty-integration"
fi

# Rex: restore running server CLI precedence after Nix/Homebrew reorder PATH.
if [[ -n "${REX_BIN_DIR:-}" ]]; then
  path=("$REX_BIN_DIR" $path)
fi

# Rex reads OSC 7 (cwd) and OSC 133 (prompt marks) and renders kitty placeholder images.
if [[ "${TERM_PROGRAM:-}" == "rex" ]]; then
  export CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1

  typeset -gi __rex_cmd_ran=0
  __rex_osc7() {
    emulate -L zsh
    setopt extendedglob
    local LC_ALL=C
    builtin printf '\e]7;file://%s%s\e\\' "$HOST" \
      "${PWD//(#m)([^@-Za-z&-;_~])/%${(l:2::0:)$(([##16]#MATCH))}}"
  }
  __rex_precmd() {
    local ret=$?
    if (( __rex_cmd_ran )); then
      builtin printf '\e]133;D;%d\a' $ret
      __rex_cmd_ran=0
    fi
    __rex_osc7
    builtin printf '\e]133;A\a'
    [[ $PS1 == *$'\e]133;B\a'* ]] || PS1+=$'%{\e]133;B\a%}'
    return $ret
  }
  __rex_preexec() {
    __rex_cmd_ran=1
    builtin printf '\e]133;C\a'
  }
  # Prepend so $? is still the last command's exit status.
  precmd_functions=(__rex_precmd $precmd_functions)
  preexec_functions+=(__rex_preexec)
fi
