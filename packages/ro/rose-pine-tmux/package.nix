{
  tmuxPlugins,
  fetchFromGitHub,
  lib,
  nix-update-script,
}:
tmuxPlugins.mkTmuxPlugin {
  pluginName = "rose-pine";
  rtpFilePath = "rose-pine.tmux";
  version = "0-unstable-2026-11-03";

  src = fetchFromGitHub {
    owner = "rose-pine";
    repo = "tmux";
    rev = "39e39e76f6710b40a4b66222c6688ece1da8d3a4";
    hash = "sha256-Uv+j4sV+EO1RuQW73637S2DaZtNKJEpI3DNuOxmPDc4=";
  };

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    homepage = "https://github.com/rose-pine/tmux";
    description = "Rose Pine theme for tmux";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
