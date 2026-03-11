{
  tmuxPlugins,
  fetchFromGitLab,
  lib,
  nix-update-script,
}:
let
  version = "1.1.2";
in
tmuxPlugins.mkTmuxPlugin {
  pluginName = "tokyonight";
  rtpFilePath = "tokyonight.tmux";
  inherit version;

  src = fetchFromGitLab {
    owner = "mokrinsky";
    repo = "tokyonight-extra";
    tag = version;
    hash = "sha256-xTDfCvyKT+IH0iDS3HGAiEsKbibEdfn7z83Ppb5cMeA=";
  };

  # the plugin lives in tmux/ of the repository
  sourceRoot = "source/tmux";

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Tokyo Night theme for tmux, based on rose-pine/tmux";
    homepage = "https://gitlab.com/mokrinsky/tokyonight-extra";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
