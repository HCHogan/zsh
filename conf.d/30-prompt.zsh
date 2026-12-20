# Prompt setup (Starship).

if [[ "$TERM" != "dumb" && "$TERM" != "linux" ]] && (( $+commands[starship] )); then
  # Use repo fallback starship.toml when neither STARSHIP_CONFIG nor ~/.config/starship.toml exists.
  if [[ -z "${STARSHIP_CONFIG:-}" && ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml" ]]; then
    export STARSHIP_CONFIG="$ZSH_CONFIG_DIR/extra/starship.toml"
  fi
  _zsh_cached_eval starship starship init zsh
fi
