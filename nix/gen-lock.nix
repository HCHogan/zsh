{pkgs}: let
  inherit (pkgs) lib;
  plugins = import ./plugins.nix {inherit pkgs;};

  extractSource = entry: let
    p = entry.pkg;
    src = p.src or {};
    rawGitUrl = src.gitRepoUrl or null;
    rawUrl = src.url or null;
    archiveMatch =
      if rawUrl != null
      then builtins.match "^(https://[^/]+/[^/]+/[^/]+)/archive/(refs/tags/)?([^/]+)\\.(zip|tar\\.gz)$" rawUrl
      else null;
    gitUrlMatch =
      if rawUrl != null && lib.hasSuffix ".git" rawUrl
      then rawUrl
      else null;
  in
    if rawGitUrl != null
    then {
      url = lib.removeSuffix "/" rawGitUrl;
      rev =
        if (src.tag or null) != null
        then src.tag
        else lib.removePrefix "refs/tags/" src.rev;
    }
    else if gitUrlMatch != null
    then {
      url = gitUrlMatch;
      rev =
        if (src.tag or null) != null
        then src.tag
        else lib.removePrefix "refs/tags/" src.rev;
    }
    else if archiveMatch != null
    then {
      url = "${builtins.elemAt archiveMatch 0}.git";
      rev = builtins.elemAt archiveMatch 2;
    }
    else throw "gen-lock: cannot extract git url/rev for plugin '${entry.name}'";

  sorted = lib.sort (a: b: a.name < b.name) plugins;

  formatLine = entry: let
    info = extractSource entry;
    sub =
      if entry.submodules
      then "1"
      else "0";
  in "${entry.name}\t${info.url}\t${info.rev}\t${sub}";

  generatedText = ''
    # Auto-generated from nix/plugins.nix by `just lock` (nix run .#gen-lock).
    # Do not edit manually; used by lib/plugins.zsh on non-Nix machines.
    # Format: <name><TAB><git_url><TAB><rev><TAB><submodules:0|1>
    ${lib.concatMapStringsSep "\n" formatLine sorted}
  '';

  generatedFile = pkgs.writeText "plugins.lock" generatedText;
in {
  inherit generatedFile;

  script = pkgs.writeShellScriptBin "gen-zsh-lock" ''
    set -euo pipefail
    out="''${1:-plugins.lock}"
    mkdir -p "$(dirname "$out")"
    cp -f "${generatedFile}" "$out"
    chmod 644 "$out"
    echo "Wrote $out ($(grep -cv '^#' "$out") plugins)"
  '';

  check = pkgs.runCommand "check-plugins-lock" {} ''
    if ! diff -u "${../plugins.lock}" "${generatedFile}"; then
      echo ""
      echo "plugins.lock is out of date. Run 'just lock' (nix run .#gen-lock)." >&2
      exit 1
    fi
    touch "$out"
  '';
}
