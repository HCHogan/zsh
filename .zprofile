# Login shell setup (runs after /etc/zprofile and macOS path_helper).

# On Nix/Home Manager hosts, ~/.zshenv sets ZSH_HM_SESSION_VARS so login shells
# source hm-session-vars.sh here, after macOS path_helper reorders PATH.
if [[ -n "${ZSH_HM_SESSION_VARS:-}" && -r "$ZSH_HM_SESSION_VARS" ]]; then
  source "$ZSH_HM_SESSION_VARS"
fi

# Non-Nix fallback: configure Homebrew and common user bin dirs without forking `brew shellenv`.
if [[ -z "${ZSH_NIX_MANAGED:-}" ]]; then
  typeset -U path PATH

  if [[ "$OSTYPE" == darwin* && -z "${HOMEBREW_PREFIX:-}" ]]; then
    if [[ -d /opt/homebrew ]]; then
      export HOMEBREW_PREFIX="/opt/homebrew"
    elif [[ -d /usr/local/Homebrew ]]; then
      export HOMEBREW_PREFIX="/usr/local"
    fi
    if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
      export HOMEBREW_CELLAR="$HOMEBREW_PREFIX/Cellar"
      export HOMEBREW_REPOSITORY="$HOMEBREW_PREFIX"
      export INFOPATH="$HOMEBREW_PREFIX/share/info:${INFOPATH:-}"
      path=("$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/sbin" $path)
      [[ -d /opt/homebrew/opt/rustup/bin ]] && path=("/opt/homebrew/opt/rustup/bin" $path)
    fi
  fi

  for _dir in "$HOME/.local/bin" "$HOME/.cargo/bin" "$HOME/.ghcup/bin" "$HOME/.moon/bin"; do
    [[ -d "$_dir" ]] && path=("$_dir" $path)
  done
  unset _dir
fi

# Machine-local login profile overrides (ignored by git).
[[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/zprofile.local" ]] \
  && source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/zprofile.local"
