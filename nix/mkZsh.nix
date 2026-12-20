{pkgs}: let
  inherit (pkgs) lib;
  fs = lib.fileset;

  plugins = import ./plugins.nix {inherit pkgs;};

  configSrc = fs.toSource {
    root = ./..;
    fileset = fs.unions [
      ../.zshenv
      ../.zprofile
      ../.zshrc
      ../conf.d
      ../functions
      ../lib
      ../extra
      ../plugins.lock
    ];
  };

  pluginDir = pkgs.linkFarm "hank-zsh-plugins" (map (entry: {
      name = entry.linkName;
      path = "${entry.pkg}/${entry.nixSubdir}";
    })
    plugins);

  # Pre-generate carapace completions only for commands that lack native Zsh completions.
  # Binding the whole carapace bridge overrides git/ssh native completions and breaks fzf-tab.
  carapaceCommands =
    ["claude" "docker-compose" "lazygit"]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      "codesign"
      "launchctl"
      "security"
      "xcrun"
    ];

  carapaceCompletions =
    pkgs.runCommand "carapace-zsh-completions" {
      nativeBuildInputs = [pkgs.carapace];
    } ''
      export HOME=$TMPDIR
      mkdir -p "$out"
      ${lib.concatMapStrings (c: "carapace ${c} zsh > \"$out/${c}.zsh\"\n") carapaceCommands}
      # Pin carapace binary path so completions work even without carapace in PATH.
      sed -i 's|xargs carapace |xargs ${pkgs.carapace}/bin/carapace |' "$out"/*.zsh
    '';

  mkWrapped = {
    name,
    zdotdirExpr,
  }:
    pkgs.writeShellScriptBin name ''
      export ZDOTDIR="${zdotdirExpr}"
      export ZSH_NIX_MANAGED=1
      export ZSH_PLUGIN_DIR="${pluginDir}"
      export ZSH_CARAPACE_DIR="${carapaceCompletions}"
      export ZSH_HELPDIR="${pkgs.zsh}/share/zsh/${pkgs.zsh.version}/help"
      exec "${pkgs.zsh}/bin/zsh" "$@"
    '';

  # Syntax check every Zsh file in the repository with `zsh -n`.
  syntaxCheck =
    pkgs.runCommand "check-zsh-syntax" {
      nativeBuildInputs = [pkgs.zsh];
    } ''
      set -euo pipefail
      for f in "${configSrc}/.zshenv" "${configSrc}/.zprofile" "${configSrc}/.zshrc" "${configSrc}"/conf.d/*.zsh "${configSrc}"/lib/*.zsh "${configSrc}"/functions/*; do
        zsh -n "$f"
      done
      touch "$out"
    '';
in {
  inherit
    configSrc
    pluginDir
    carapaceCompletions
    carapaceCommands
    syntaxCheck
    ;

  default = mkWrapped {
    name = "zsh";
    zdotdirExpr = "${configSrc}";
  };

  dev = mkWrapped {
    name = "zsh-dev";
    zdotdirExpr = "\${ZSH_CONFIG_DIR:-\$HOME/.config/zsh-config}";
  };
}
