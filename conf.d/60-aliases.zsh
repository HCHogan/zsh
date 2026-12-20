# Aliases (default flags for base commands) and zsh-abbr (expanding shortcuts).

# --- Base command aliases (kept non-expanding to keep the prompt uncluttered) ---

if (( $+commands[eza] )); then
  alias ls='eza --color=auto --icons=auto'
  alias lt='ls --tree'
elif [[ "$OSTYPE" == darwin* ]]; then
  alias ls='ls -G'
else
  alias ls='ls --color=auto'
fi

alias l='ls -l'
alias la='ls -a'
alias lla='ls -la'

alias grep='grep --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn,.idea,.tox}'
alias mv='mv -v'
alias cp='cp -vr'
alias rm='rm -v'
alias mkdir='mkdir -p'

# --- Expanding abbreviations via zsh-abbr (falls back to aliases if zsh-abbr is absent) ---

_zsh_register_abbrs() {
  local -A _abbrs=(
    # General shortcuts
    [..]='cd ..'
    [c]='clear'
    [q]='exit'
    [lg]='lazygit'
    [nvimdiff]='nvim -d'

    # jj (jujutsu)
    [jdesc]='jj desc'
    [jn]='jj new'
    [jst]='jj st'
    [jl]='jj log'
    [jc]='jj commit'
    [ja]='jj abandon'
    [jsq]='jj squash'
    [jd]='jj diff'
    [je]='jj edit'
    [jne]='jj next'
    [jgi]='jj git init'
    [jgp]='jj git push'
    [jgf]='jj git fetch'
    [jgcl]='jj git clone --colocate'

    # git
    [g]='git'
    [ga]='git add'
    [gaa]='git add --all'
    [gap]='git add --patch'

    [gb]='git branch'
    [gba]='git branch -a'
    [gbd]='git branch -d'
    [gbD]='git branch -D'

    [gc]='git commit -v'
    [gc!]='git commit -v --amend'
    [gca]='git commit -v -a'
    [gca!]='git commit -v -a --amend'
    [gcam]='git commit -a -m'
    [gcn!]='git commit -v --no-edit --amend'

    [gco]='git checkout'
    [gcb]='git checkout -b'
    [gsw]='git switch'
    [gswc]='git switch -c'

    [gcl]='git clone'
    [gd]='git diff'
    [gdca]='git diff --cached'
    [gf]='git fetch'
    [gfa]='git fetch --all --prune'
    [gl]='git pull'
    [gpr]='git pull --rebase'
    [gp]='git push'
    [gpf]='git push --force-with-lease'
    [gpsup]='git push --set-upstream origin "$(git branch --show-current)"'

    [glo]='git log --oneline --decorate'
    [glog]='git log --oneline --decorate --graph'
    [gloga]='git log --oneline --decorate --graph --all'

    [gm]='git merge'
    [grb]='git rebase'
    [grba]='git rebase --abort'
    [grbc]='git rebase --continue'
    [grbi]='git rebase -i'

    [gr]='git remote'
    [grv]='git remote -v'
    [grh]='git reset'
    [grhh]='git reset --hard'
    [grs]='git restore'
    [grst]='git restore --staged'

    [gsb]='git status -sb'
    [gss]='git status -s'
    [gst]='git status'
    [gsh]='git show'

    [gsta]='git stash push'
    [gstp]='git stash pop'
    [gstl]='git stash list'

    [grt]='cd "$(git rev-parse --show-toplevel || echo .)"'
  )

  if [[ "$OSTYPE" == linux* ]]; then
    _abbrs+=(
      [settings]='gnome-control-center'
      [cleanram]="sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'"
      [trim_all]='sudo fstrim -va'
    )
  fi

  local _k _v
  if (( $+parameters[ABBR_REGULAR_SESSION_ABBREVIATIONS] )); then
    for _k _v in "${(@kv)_abbrs}"; do
      ABBR_REGULAR_SESSION_ABBREVIATIONS[${(qqq)_k}]=${(qqq)_v}
    done
  else
    for _k _v in "${(@kv)_abbrs}"; do
      alias -- "${_k}=${_v}"
    done
  fi
}

_zsh_register_abbrs
unfunction _zsh_register_abbrs
