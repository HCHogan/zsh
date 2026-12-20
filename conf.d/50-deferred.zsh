# Deferred phase: runs immediately after the first prompt is drawn via zsh-defer.

if [[ -r "$ZSH_PLUGIN_DIR/zsh-defer/zsh-defer.plugin.zsh" ]]; then
  source "$ZSH_PLUGIN_DIR/zsh-defer/zsh-defer.plugin.zsh"
  _zsh_defer() { zsh-defer "$@"; }
else
  _zsh_defer() { "$@"; }
fi

# --- 1. External CLI tools (cached init + graceful fallback when absent) ---

_zsh_init_tools() {
  # fzf default options (also honored by fzf-tab & fzf-git.sh).
  export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:---height 40% --layout=reverse --border}"

  # zoxide
  if (( $+commands[zoxide] )); then
    _zsh_cached_eval zoxide zoxide init zsh
  fi

  # direnv (also trigger once for initial directory since we are deferred past first precmd).
  if (( $+commands[direnv] )); then
    _zsh_cached_eval direnv direnv hook zsh
    (( $+functions[_direnv_hook] )) && _direnv_hook
  fi

  # yazi cwd-syncing wrapper `y`
  if (( $+commands[yazi] )); then
    function y() {
      local tmp cwd
      tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
      command yazi "$@" --cwd-file="$tmp"
      IFS= read -r -d '' cwd < "$tmp"
      if [[ -n "$cwd" && "$cwd" != "$PWD" ]]; then
        builtin cd -- "$cwd"
      fi
      rm -f -- "$tmp"
    }
  fi

  # carapace targeted completions (pre-generated on Nix, cached on demand on non-Nix).
  if [[ -n "${ZSH_CARAPACE_DIR:-}" && -d "$ZSH_CARAPACE_DIR" ]]; then
    local _cf
    for _cf in "$ZSH_CARAPACE_DIR"/*.zsh(N); do
      source "$_cf"
    done
  elif (( $+commands[carapace] )); then
    local -a _carapace_cmds=(claude docker-compose lazygit)
    [[ "$OSTYPE" == darwin* ]] && _carapace_cmds+=(codesign launchctl security xcrun)
    local _cc
    for _cc in "${_carapace_cmds[@]}"; do
      _zsh_cached_eval "carapace-${_cc}" carapace "$_cc" zsh
    done
  fi

  # Keybinding hierarchy (order is intentional):
  #   1. fzf        -> sets ^R (history), ^T (files), Alt-C (cd)
  #   2. fzf-git.sh -> adds ^G^B / ^G^H / ^G^F / ^G^S ...
  #   3. television -> takes over ^T (smart autocomplete) and ^R (fallback history)
  #   4. atuin      -> takes over ^R (SQLite history); keeps ↑/↓ free for history-substring-search
  if (( $+commands[fzf] )); then
    _zsh_cached_eval fzf fzf --zsh
    # fzf --zsh rebinds ^I to fzf-completion; hand ^I back to fzf-tab.
    (( $+functions[enable-fzf-tab] )) && enable-fzf-tab
    if [[ -r "$ZSH_PLUGIN_DIR/fzf-git-sh/fzf-git.sh" ]]; then
      source "$ZSH_PLUGIN_DIR/fzf-git-sh/fzf-git.sh"
      # zsh-vi-mode sets KEYTIMEOUT=1 (10ms), so leaving single-key '^G' bound to
      # list-expand / send-break aborts ^G<key> sequences before a human can press
      # the second key. Unbinding single '^G' makes it a pure prefix key.
      local _km
      for _km in viins vicmd emacs; do
        bindkey -M "$_km" -r '^G' 2>/dev/null || true
      done
    fi
  fi

  if (( $+commands[tv] )); then
    _zsh_cached_eval tv tv init zsh
  fi

  if (( $+commands[atuin] )); then
    _zsh_cached_eval atuin atuin init zsh --disable-up-arrow
  fi
}

# --- 2. Editing plugins, aliases, and zsh-abbr ---

_zsh_init_editing_plugins() {
  if [[ -r "$ZSH_PLUGIN_DIR/zsh-autopair/autopair.zsh" ]]; then
    source "$ZSH_PLUGIN_DIR/zsh-autopair/autopair.zsh"
  fi

  if [[ -r "$ZSH_PLUGIN_DIR/zsh-abbr/zsh-abbr.plugin.zsh" ]]; then
    # Avoid stat'ing user-abbreviations on every Space press; user file still loads once at init.
    export ABBR_AUTOLOAD=0
    export ABBR_QUIET=1
    source "$ZSH_PLUGIN_DIR/zsh-abbr/zsh-abbr.plugin.zsh"
  fi

  source "$ZSH_CONFIG_DIR/conf.d/60-aliases.zsh"
}

# --- 3. Autosuggestions, substring search, and fast-syntax-highlighting ---

_zsh_init_feedback_plugins() {
  if [[ -r "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh" ]]; then
    ZSH_AUTOSUGGEST_USE_ASYNC="true"
    ZSH_AUTOSUGGEST_STRATEGY=(history completion_filtered)
    source "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh"
  fi

  if [[ -r "$ZSH_PLUGIN_DIR/zsh-history-substring-search/zsh-history-substring-search.plugin.zsh" ]]; then
    source "$ZSH_PLUGIN_DIR/zsh-history-substring-search/zsh-history-substring-search.plugin.zsh"
    for _km in viins vicmd emacs; do
      bindkey -M "$_km" '^[[A' history-substring-search-up
      bindkey -M "$_km" '^[[B' history-substring-search-down
      [[ -n "${terminfo[kcuu1]:-}" ]] && bindkey -M "$_km" "${terminfo[kcuu1]}" history-substring-search-up
      [[ -n "${terminfo[kcud1]:-}" ]] && bindkey -M "$_km" "${terminfo[kcud1]}" history-substring-search-down
    done
    bindkey -M vicmd 'k' history-substring-search-up
    bindkey -M vicmd 'j' history-substring-search-down
    unset _km
  fi

  # Must load last so it wraps all previously registered ZLE widgets cleanly.
  if [[ -r "$ZSH_PLUGIN_DIR/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh" ]]; then
    source "$ZSH_PLUGIN_DIR/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"
  fi
}

# --- 4. Final keybindings & machine-local hooks ---

_zsh_init_keybinds_and_local() {
  zle -N _sudo_command_line
  zle -N _ignore_terminal_focus_event

  local _km
  for _km in viins vicmd emacs; do
    # One-key sudo toggle: Alt+S (Option+S on macOS with macos-option-as-alt).
    bindkey -M "$_km" '\es' _sudo_command_line
    # Consume terminal focus reports before vi mode treats O as open-line-above.
    bindkey -M "$_km" '\e[I' _ignore_terminal_focus_event
    bindkey -M "$_km" '\e[O' _ignore_terminal_focus_event
  done

  bindkey -M viins '^[[H' beginning-of-line
  bindkey -M viins '^[[F' end-of-line
  bindkey -M viins '^K' kill-line

  # Runtime OrbStack integration on macOS.
  [[ -r "$HOME/.orbstack/shell/init.zsh" ]] && source "$HOME/.orbstack/shell/init.zsh"

  # Nix module extraConfig (e.g., per-host aliases like matlabcli) and user-local overrides.
  [[ -n "${ZSH_NIX_EXTRA:-}" && -r "$ZSH_NIX_EXTRA" ]] && source "$ZSH_NIX_EXTRA"
  [[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/local.zsh" ]] \
    && source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/local.zsh"
}

_zsh_defer _zsh_init_tools
_zsh_defer _zsh_init_editing_plugins
_zsh_defer _zsh_init_feedback_plugins
_zsh_defer _zsh_init_keybinds_and_local
