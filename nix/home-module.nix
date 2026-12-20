{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.hankZsh;
  zshPkgSet = import ./mkZsh.nix {inherit pkgs;};
  extraConfigFile =
    if cfg.extraConfig != ""
    then pkgs.writeText "hank-zsh-extra.zsh" cfg.extraConfig
    else null;
in {
  options.programs.hankZsh = {
    enable = lib.mkEnableOption "Hank's standalone Zsh configuration";

    package = lib.mkPackageOption pkgs "zsh" {};

    pregenerateCarapace = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Use Nix pre-generated carapace completions (claude, docker-compose, lazygit, and Darwin tools).";
    };

    extraEnv = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Additional lines appended to ~/.zshenv.";
    };

    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Host- or user-specific Zsh code sourced at the end of .zshrc.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Hand Zsh startup entirely to ZDOTDIR; prevent Home Manager from writing ~/.zshrc.
    programs.zsh.enable = lib.mkForce false;

    home.packages = [cfg.package];

    home.file.".zshenv".text = ''
      # Managed by HCHogan/zsh homeModules.default
      export ZSH_HM_SESSION_VARS="${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh"
      if [[ ! -o login && -r "$ZSH_HM_SESSION_VARS" ]]; then
        . "$ZSH_HM_SESSION_VARS"
      fi

      export ZDOTDIR="${zshPkgSet.configSrc}"
      export ZSH_NIX_MANAGED=1
      export ZSH_PLUGIN_DIR="${zshPkgSet.pluginDir}"
      ${lib.optionalString cfg.pregenerateCarapace ''export ZSH_CARAPACE_DIR="${zshPkgSet.carapaceCompletions}"''}
      export ZSH_HELPDIR="${cfg.package}/share/zsh/${cfg.package.version}/help"
      ${lib.optionalString (extraConfigFile != null) ''export ZSH_NIX_EXTRA="${extraConfigFile}"''}
      ${cfg.extraEnv}
    '';

    # compinit -C skips scanning for newly installed completions; invalidate on HM switch.
    home.activation.dropZcompdump = lib.hm.dag.entryAfter ["writeBoundary"] ''
      rm -f "${config.home.homeDirectory}/.cache/zsh/zcompdump-"*
    '';
  };
}
