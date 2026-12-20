# Run the Nix-wrapped Zsh directly
run:
    nix run .

# Run zsh-dev reading this repo directly (instant edits, no rebuild)
dev:
    ZSH_CONFIG_DIR="$PWD" nix run .#zsh-dev

# Regenerate plugins.lock from nix/plugins.nix
lock:
    nix run .#gen-lock

# Build default and zsh-dev packages
build-all:
    nix build .#default .#zsh-dev --no-link

# Format Nix files
fmt:
    nix fmt

# Run flake checks + formatting + deadnix lint
check:
    nix flake check
    alejandra --check .
    deadnix --fail .

# Update nixpkgs and regenerate plugins.lock
up:
    nix flake update
    just lock
