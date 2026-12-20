{
  description = "Hank's Zsh configuration (Nix-packaged + pure-Zsh fallback via plugins.lock)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = {nixpkgs, ...}: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

    mkPkgs = system:
      import nixpkgs {
        inherit system;
        # zsh-abbr is licensed under cc-by-nc-sa-40 / hl3 in nixpkgs.
        config.allowUnfree = true;
      };
  in {
    homeModules.default = import ./nix/home-module.nix;

    packages = forAllSystems (system: let
      zshSet = import ./nix/mkZsh.nix {pkgs = mkPkgs system;};
    in {
      default = zshSet.default;
      zsh-dev = zshSet.dev;
    });

    apps = forAllSystems (system: let
      pkgs = mkPkgs system;
      zshSet = import ./nix/mkZsh.nix {inherit pkgs;};
      genLock = import ./nix/gen-lock.nix {inherit pkgs;};
    in {
      default = {
        type = "app";
        program = "${zshSet.default}/bin/zsh";
      };
      gen-lock = {
        type = "app";
        program = "${genLock.script}/bin/gen-zsh-lock";
      };
    });

    checks = forAllSystems (system: let
      pkgs = mkPkgs system;
      zshSet = import ./nix/mkZsh.nix {inherit pkgs;};
      genLock = import ./nix/gen-lock.nix {inherit pkgs;};
    in {
      plugins-lock = genLock.check;
      zsh-syntax = zshSet.syntaxCheck;
    });

    devShells = forAllSystems (system: let
      pkgs = mkPkgs system;
      zshSet = import ./nix/mkZsh.nix {inherit pkgs;};
    in {
      default = pkgs.mkShell {
        packages = [
          zshSet.dev
          pkgs.alejandra
          pkgs.deadnix
          pkgs.just
        ];
      };
    });

    formatter = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      pkgs.writeShellApplication {
        name = "alejandra-fmt";
        runtimeInputs = [pkgs.alejandra];
        text = ''
          if [ $# -eq 0 ]; then
            exec alejandra .
          else
            exec alejandra "$@"
          fi
        '';
      });
  };
}
