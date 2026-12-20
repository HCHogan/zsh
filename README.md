# Hank's Zsh Config

Nix-packaged Zsh configuration with pure Zsh files at the repository root and a zero-Nix fallback bootstrapped from `plugins.lock`.

## Highlights

- **Single source of truth for plugins**: `nix/plugins.nix` builds both the Nix store plugin directory (`ZSH_PLUGIN_DIR`) and `plugins.lock` (`just lock`), so Nix and non-Nix machines run the exact same pinned revisions.
- **Fast startup via `zsh-defer` + mtime-cached tool init**: completion (`compinit -C`), `fzf-tab` (with `eza`/`bat`/`ps`/`git`/`systemctl` previews), `zsh-vi-mode`, and `starship` load synchronously; CLI integrations (`zoxide`, `direnv`, `yazi`, `fzf`, `fzf-git.sh`, `television`, `atuin`, `carapace`), `zsh-autopair`, `zsh-abbr`, `zsh-autosuggestions`, `zsh-history-substring-search`, and `fast-syntax-highlighting` run in a strict deferred queue right after the first prompt.
- **Runtime tool detection**: every external CLI (`starship`, `eza`, `bat`, `fzf`, `tv`, `atuin`, `zoxide`, `direnv`, `yazi`, `carapace`) is detected via `(( $+commands[...] ))` and degrades cleanly when absent.
- **Keybinding layout**:
  - `Ctrl+R`: `atuin` (falls back to `tv` / `fzf`)
  - `↑` / `↓` (and `k` / `j` in `vicmd`): `zsh-history-substring-search`
  - `Ctrl+T`: `television` smart autocomplete (falls back to `fzf`)
  - `Alt+C`: `fzf` directory jump
  - `Ctrl+G Ctrl+B/H/F/S`: `fzf-git.sh`
  - `<Tab>`: `fzf-tab` with previews
  - `Alt+S`: toggle `sudo` / `sudo -e` on the current or previous command

## Nix / Home Manager Usage

Add this flake as an input and import `inputs.zsh.homeModules.default`:

```nix
{
  programs.hankZsh = {
    enable = true;
    # extraConfig = '' ... '';
  };
}
```

Standalone packages:

```sh
just run        # run the Nix-wrapped Zsh (nix run .)
just dev        # run zsh-dev reading the local repo directly (instant edits)
just lock       # regenerate plugins.lock from nix/plugins.nix
just check      # nix flake check + alejandra + deadnix
just up         # flake update + regenerate plugins.lock
```

## Non-Nix Machine Setup

Clone directly to `~/.config/zsh` and point `ZDOTDIR` at it in `~/.zshenv`:

```sh
git clone https://github.com/HCHogan/zsh ~/.config/zsh
echo 'export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"' >> ~/.zshenv
```

On the first interactive launch, missing plugins are cloned and checked out to the exact revisions in `plugins.lock` under `~/.local/share/zsh/plugins/`. After pulling updates, run `zsh-plug-update` to sync plugins to the new lockfile.

Put machine-local overrides in `~/.config/zsh/local.zsh` or `~/.config/zsh/zprofile.local`.
