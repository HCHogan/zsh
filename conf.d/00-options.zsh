# Core Zsh options, history, umask, man pager colors, and runtime env hooks.

HISTSIZE=10000
SAVEHIST=10000
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"

setopt \
  AUTOCD \
  AUTO_MENU \
  AUTO_PARAM_SLASH \
  COMPLETE_IN_WORD \
  NO_MENU_COMPLETE \
  ALWAYS_TO_END \
  NOHUP \
  INTERACTIVE_COMMENTS \
  NOBEEP \
  NO_FLOW_CONTROL \
  NO_NOMATCH \
  NO_EQUALS \
  HIST_FCNTL_LOCK \
  EXTENDED_HISTORY \
  HIST_IGNORE_ALL_DUPS \
  HIST_IGNORE_DUPS \
  HIST_IGNORE_SPACE \
  HIST_SAVE_NO_DUPS \
  SHARE_HISTORY \
  NO_APPEND_HISTORY \
  NO_HIST_EXPIRE_DUPS_FIRST \
  NO_HIST_FIND_NO_DUPS \
  HIST_NO_FUNCTIONS \
  HIST_REDUCE_BLANKS

umask 022

# Colorized man pages via less (requires real ESC bytes, so lives in Zsh rather than POSIX env).
export LESS="${LESS:---RAW-CONTROL-CHARS}"
export MANPAGER="${MANPAGER:-less -s -M +Gg}"
export LESS_TERMCAP_mb=$'\e[1;32m'
export LESS_TERMCAP_md=$'\e[1;32m'
export LESS_TERMCAP_me=$'\e[0m'
export LESS_TERMCAP_se=$'\e[0m'
export LESS_TERMCAP_so=$'\e[01;33m'
export LESS_TERMCAP_ue=$'\e[0m'
export LESS_TERMCAP_us=$'\e[1;4;31m'

# Runtime Lean toolchain manager (installed per-machine, not via Nix).
if [[ -f "$HOME/.elan/env" ]]; then
  source "$HOME/.elan/env"
fi
