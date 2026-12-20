# Interactive shell entrypoint.
[[ -o interactive ]] || return

typeset -g ZSH_CONFIG_DIR="${ZDOTDIR:-${XDG_CONFIG_HOME:-$HOME/.config}/zsh}"
typeset -U path cdpath fpath manpath

if [[ -n "${ZSH_HELPDIR:-}" && -d "$ZSH_HELPDIR" ]]; then
  HELPDIR="$ZSH_HELPDIR"
fi

# Plugin resolution (Nix store linkFarm vs. non-Nix git bootstrap from plugins.lock).
source "$ZSH_CONFIG_DIR/lib/plugins.zsh"

# Cache `cmd args...` init output under ~/.cache/zsh/init/<name>.zsh, invalidated
# when the resolved binary path or mtime changes.
_zsh_cached_eval() {
  local name="$1"; shift
  local bin="${commands[$1]:-}"
  [[ -n "$bin" ]] || return 1

  local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/init"
  local cache_file="$cache_dir/${name}.zsh"
  local stamp_file="$cache_dir/${name}.stamp"
  local real_bin="${bin:A}"
  local stamp="$real_bin"

  if zmodload -F zsh/stat b:zstat 2>/dev/null; then
    local -a _st
    if zstat -A _st +mtime -- "$real_bin" 2>/dev/null; then
      stamp="${real_bin}:${_st[1]}"
    fi
  fi

  if [[ ! -r "$cache_file" || ! -r "$stamp_file" || "$(<"$stamp_file")" != "$stamp" ]]; then
    mkdir -p "$cache_dir"
    local tmp="$cache_file.tmp.$$"
    if "$@" >| "$tmp" 2>/dev/null; then
      mv -f "$tmp" "$cache_file"
      print -r -- "$stamp" >| "$stamp_file"
    else
      rm -f "$tmp"
      return 1
    fi
  fi

  source "$cache_file"
}

# Synchronous phase (must finish before the first prompt is drawn):
#   00-options     -> shell options, history, umask, LESS_TERMCAP, elan
#   10-completion  -> fpath, compinit -C, fzf-tab & preview styles, sops completion
#   20-vi-mode     -> zsh-vi-mode (sourcing mode, avoids stomping later bindings)
#   30-prompt      -> starship
#   40-terminal    -> Ghostty / Rex integration (OSC 7/133, REX_BIN_DIR)
# Deferred phase (runs right after first prompt via zsh-defer):
#   50-deferred    -> CLI tools, autopair, abbr, aliases, autosuggestions,
#                     history-substring-search, fast-syntax-highlighting, keybinds, local hooks
source "$ZSH_CONFIG_DIR/conf.d/00-options.zsh"
source "$ZSH_CONFIG_DIR/conf.d/10-completion.zsh"
source "$ZSH_CONFIG_DIR/conf.d/20-vi-mode.zsh"
source "$ZSH_CONFIG_DIR/conf.d/30-prompt.zsh"
source "$ZSH_CONFIG_DIR/conf.d/40-terminal.zsh"
source "$ZSH_CONFIG_DIR/conf.d/50-deferred.zsh"
