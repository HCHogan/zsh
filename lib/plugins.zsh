# Plugin directory setup and non-Nix git bootstrapper driven by plugins.lock.

if [[ "${ZSH_NIX_MANAGED:-0}" == "1" && -n "${ZSH_PLUGIN_DIR:-}" && -d "$ZSH_PLUGIN_DIR" ]]; then
  zsh-plug-update() {
    print -r -- "Plugins are Nix-managed ($ZSH_PLUGIN_DIR). Update via 'just up' in zsh-config."
  }
else
  export ZSH_PLUGIN_DIR="${ZSH_PLUGIN_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins}"

  _zsh_plug_install_one() {
    local name="$1" url="$2" rev="$3" submodules="$4"
    local dest="$ZSH_PLUGIN_DIR/$name"

    if [[ ! -d "$dest/.git" ]]; then
      mkdir -p "$ZSH_PLUGIN_DIR"
      print -r -- "[zsh] cloning $name @ $rev..."
      if ! git clone --filter=blob:none --no-checkout "$url" "$dest" >/dev/null 2>&1; then
        print -u2 -r -- "[zsh] failed to clone $name from $url"
        return 1
      fi
    fi

    if ! git -C "$dest" rev-parse --verify "${rev}^{commit}" >/dev/null 2>&1; then
      git -C "$dest" fetch --depth=1 origin "$rev" >/dev/null 2>&1 \
        || git -C "$dest" fetch --tags origin >/dev/null 2>&1
    fi

    if ! git -C "$dest" checkout --detach --quiet "$rev" 2>/dev/null; then
      print -u2 -r -- "[zsh] failed to checkout $name @ $rev"
      return 1
    fi

    if [[ "$submodules" == "1" ]]; then
      git -C "$dest" submodule update --init --recursive --quiet 2>/dev/null || true
    fi
  }

  zsh-plug-update() {
    local lockfile="$ZSH_CONFIG_DIR/plugins.lock"
    if [[ ! -r "$lockfile" ]]; then
      print -u2 -r -- "[zsh] missing lockfile: $lockfile"
      return 1
    fi
    if ! (( $+commands[git] )); then
      print -u2 -r -- "[zsh] git is required to sync plugins on non-Nix machines"
      return 1
    fi

    local name url rev submodules
    local -i synced=0
    while IFS=$'\t' read -r name url rev submodules; do
      [[ -z "$name" || "$name" == \#* ]] && continue
      _zsh_plug_install_one "$name" "$url" "$rev" "$submodules" && (( synced++ ))
    done < "$lockfile"

    # Invalidate completion cache after plugin updates.
    rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-"*(N)
    print -r -- "[zsh] synced $synced plugins into $ZSH_PLUGIN_DIR"
  }

  # Auto-bootstrap on first start if any locked plugin directory is missing.
  _zsh_plug_bootstrap() {
    local lockfile="$ZSH_CONFIG_DIR/plugins.lock"
    [[ -r "$lockfile" ]] || return 0
    (( $+commands[git] )) || return 0

    local name url rev submodules
    local -i missing=0
    while IFS=$'\t' read -r name url rev submodules; do
      [[ -z "$name" || "$name" == \#* ]] && continue
      if [[ ! -d "$ZSH_PLUGIN_DIR/$name" ]]; then
        _zsh_plug_install_one "$name" "$url" "$rev" "$submodules"
        missing=1
      fi
    done < "$lockfile"

    if (( missing )); then
      rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-"*(N)
    fi
  }

  _zsh_plug_bootstrap
  unfunction _zsh_plug_bootstrap
fi
