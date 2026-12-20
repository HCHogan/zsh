{pkgs}:
# Single source of truth for Zsh plugins.
# Both the Nix linkFarm (ZSH_PLUGIN_DIR) and the non-Nix plugins.lock are derived from here.
# Every entry maps its nixpkgs output subdirectory to the exact upstream repo root layout
# so Nix and non-Nix share identical relative entry paths.
[
  {
    name = "zsh-defer";
    pkg = pkgs.zsh-defer;
    nixSubdir = "share/zsh-defer";
    linkName = "zsh-defer";
    submodules = false;
  }
  {
    name = "zsh-completions";
    pkg = pkgs.zsh-completions;
    nixSubdir = "share/zsh/site-functions";
    linkName = "zsh-completions/src";
    submodules = false;
  }
  {
    name = "zsh-fzf-tab";
    pkg = pkgs.zsh-fzf-tab;
    nixSubdir = "share/fzf-tab";
    linkName = "zsh-fzf-tab";
    submodules = false;
  }
  {
    name = "zsh-vi-mode";
    pkg = pkgs.zsh-vi-mode;
    nixSubdir = "share/zsh-vi-mode";
    linkName = "zsh-vi-mode";
    submodules = false;
  }
  {
    name = "fzf-git-sh";
    pkg = pkgs.fzf-git-sh;
    nixSubdir = "share/fzf-git-sh";
    linkName = "fzf-git-sh";
    submodules = false;
  }
  {
    name = "zsh-autopair";
    pkg = pkgs.zsh-autopair;
    nixSubdir = "share/zsh/zsh-autopair";
    linkName = "zsh-autopair";
    submodules = false;
  }
  {
    name = "zsh-abbr";
    pkg = pkgs.zsh-abbr;
    nixSubdir = "share/zsh/zsh-abbr";
    linkName = "zsh-abbr";
    # zsh-abbr bundles zsh-job-queue as a git submodule.
    submodules = true;
  }
  {
    name = "zsh-autosuggestions";
    pkg = pkgs.zsh-autosuggestions;
    nixSubdir = "share/zsh-autosuggestions";
    linkName = "zsh-autosuggestions";
    submodules = false;
  }
  {
    name = "zsh-history-substring-search";
    pkg = pkgs.zsh-history-substring-search;
    nixSubdir = "share/zsh-history-substring-search";
    linkName = "zsh-history-substring-search";
    submodules = false;
  }
  {
    name = "zsh-fast-syntax-highlighting";
    pkg = pkgs.zsh-fast-syntax-highlighting;
    nixSubdir = "share/zsh/plugins/fast-syntax-highlighting";
    linkName = "zsh-fast-syntax-highlighting";
    submodules = false;
  }
]
