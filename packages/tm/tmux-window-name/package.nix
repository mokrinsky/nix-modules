{
  tmuxPlugins,
  fetchFromGitHub,
  lib,
  python3,
  ps,
  nix-update-script,
}:
let
  pythonEnv = python3.withPackages (ps: [ ps.libtmux ]);
in
tmuxPlugins.mkTmuxPlugin {
  pluginName = "tmux-window-name";
  rtpFilePath = "tmux_window_name.tmux";
  version = "0-unstable-2026-09-20";

  src = fetchFromGitHub {
    owner = "ofirgall";
    repo = "tmux-window-name";
    rev = "c32497f249888c3f98cb245f78a0bcc8d05b2a46";
    hash = "sha256-gBNgLG3NGSd6zF8SuzXCNPj1AbF1S18L5cgNdxQPQhA=";
  };

  # use a python with libtmux instead of whatever is in PATH: the libtmux
  # check calls `python` (often missing), the script uses `env python3`
  postPatch = ''
    substituteInPlace tmux_window_name.tmux \
      --replace-fail 'python -c' '${lib.getExe pythonEnv} -c'
    substituteInPlace scripts/rename_session_windows.py \
      --replace-fail '#!/usr/bin/env python3' '#!${lib.getExe pythonEnv}' \
      --replace-fail "['ps'," "['${lib.getExe' ps "ps"}',"
  '';

  doCheck = true;
  nativeCheckInputs = [
    (python3.withPackages (ps: [
      ps.libtmux
      ps.pytest
    ]))
  ];
  checkPhase = ''
    runHook preCheck
    # keep pytest from writing caches into the installed tree
    PYTHONPATH=scripts PYTHONDONTWRITEBYTECODE=1 pytest -p no:cacheprovider tests
    runHook postCheck
  '';

  meta = {
    homepage = "https://github.com/ofirgall/tmux-window-name";
    description = "Tmux plugin that names windows smartly, like IDEs do for tabs";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
# mkTmuxPlugin replaces passthru.updateScript with a bare nix-update-script,
# which cannot tell the version of a package pinned to a commit
// {
  updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };
}
