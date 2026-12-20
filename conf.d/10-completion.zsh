# Completion system, fpath deduplication, compinit -C, and fzf-tab with previews.

# 1. Assemble fpath BEFORE compinit (including Homebrew on macOS and Nix profiles).
fpath=("$ZSH_CONFIG_DIR/functions" $fpath)

if [[ -d "$ZSH_PLUGIN_DIR/zsh-completions/src" ]]; then
  fpath=("$ZSH_PLUGIN_DIR/zsh-completions/src" $fpath)
fi

if [[ -n "${NIX_PROFILES:-}" ]]; then
  for _p in ${(z)NIX_PROFILES}; do
    [[ -d "$_p/share/zsh/site-functions" ]] && fpath+=("$_p/share/zsh/site-functions")
    [[ -d "$_p/share/zsh/$ZSH_VERSION/functions" ]] && fpath+=("$_p/share/zsh/$ZSH_VERSION/functions")
    [[ -d "$_p/share/zsh/vendor-completions" ]] && fpath+=("$_p/share/zsh/vendor-completions")
  done
  unset _p
fi

if [[ "$OSTYPE" == darwin* ]]; then
  _brew_site="${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh/site-functions"
  [[ -d "$_brew_site" ]] && fpath=("$_brew_site" $fpath)
  unset _brew_site
fi

# 2. Deduplicate fpath by realpath while preserving original symlink names
#    (replacing with /nix/store/... realpaths makes compaudit flag fpath insecure).
#    Drop only version-mismatched /usr/share/zsh/*/functions entries so Apple's
#    /bin/zsh 5.9 keeps its own compdump/compinstall functions.
typeset -A _fp_seen
typeset -a _fp_clean
for _d in $fpath; do
  [[ $_d == /usr/share/zsh/*/functions && $_d != /usr/share/zsh/$ZSH_VERSION/functions ]] && continue
  [[ -n ${_fp_seen[${_d:A}]} ]] && continue
  _fp_seen[${_d:A}]=1
  _fp_clean+=($_d)
done
fpath=($_fp_clean)
unset _fp_seen _fp_clean _d

# 3. Autoload local custom functions and initialize completion cache.
autoload -Uz \
  _auto_eza_ls \
  _ignore_terminal_focus_event \
  _sops_files \
  _sudo_command_line \
  _sudo_replace_buffer \
  _zsh_autosuggest_strategy_completion_filtered \
  proxy \
  unproxy

zmodload zsh/complist
autoload -Uz compinit
_zdump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"
[[ -d "${_zdump:h}" ]] || mkdir -p "${_zdump:h}"
compinit -C -d "$_zdump"
unset _zdump

# 4. Base completion styles & sops file completion fix.
zstyle ':completion:*' menu no
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

compdef _sops_files sops

# 5. fzf-tab (must load synchronously right after compinit, before ZLE/highlighting plugins).
if (( $+commands[fzf] )) && [[ -r "$ZSH_PLUGIN_DIR/zsh-fzf-tab/fzf-tab.plugin.zsh" ]]; then
  source "$ZSH_PLUGIN_DIR/zsh-fzf-tab/fzf-tab.plugin.zsh"

  zstyle ':fzf-tab:*' switch-group ',' '.'
  zstyle ':fzf-tab:*' use-fzf-default-opts yes

  # Directory preview for cd / zoxide.
  if (( $+commands[eza] )); then
    zstyle ':fzf-tab:complete:(cd|__zoxide_z):*' fzf-preview 'eza -1 --color=always $realpath'
  else
    zstyle ':fzf-tab:complete:(cd|__zoxide_z):*' fzf-preview 'ls -1 $realpath'
  fi

  # File/directory preview for common editors and pagers.
  if (( $+commands[bat] && $+commands[eza] )); then
    zstyle ':fzf-tab:complete:(nvim|vim|bat|cat|less|head|tail):*' fzf-preview \
      '[[ -d $realpath ]] && eza -1 --color=always $realpath || bat --color=always --style=numbers --line-range=:100 $realpath'
  elif (( $+commands[bat] )); then
    zstyle ':fzf-tab:complete:(nvim|vim|bat|cat|less|head|tail):*' fzf-preview \
      '[[ -d $realpath ]] && ls -1 $realpath || bat --color=always --style=numbers --line-range=:100 $realpath'
  fi

  # Process preview for kill / killall.
  zstyle ':completion:*:*:*:*:processes' command 'ps -u $USER -o pid,user,comm -w -w'
  zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview \
    '[[ $group == "[process ID]" ]] && ps -p $word -o pid,ppid,user,%cpu,%mem,command'
  zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-flags '--preview-window=down:3:wrap'

  # Git branch/commit/diff previews.
  zstyle ':fzf-tab:complete:git-(add|diff|restore):*' fzf-preview \
    'git diff --color=always -- $realpath 2>/dev/null | head -n 100'
  zstyle ':fzf-tab:complete:git-log:*' fzf-preview \
    'git log --color=always --oneline -n 30 $word 2>/dev/null'
  zstyle ':fzf-tab:complete:git-(checkout|switch|merge|rebase):*' fzf-preview \
    'case "$group" in
      "modified file") git diff --color=always -- $word 2>/dev/null ;;
      *) git log --color=always --oneline --graph -n 25 $word 2>/dev/null ;;
    esac'

  # Systemd unit preview on Linux.
  if [[ "$OSTYPE" == linux* ]]; then
    zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview 'SYSTEMD_COLORS=1 systemctl status $word 2>/dev/null'
  fi
fi
