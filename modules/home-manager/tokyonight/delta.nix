{ tokyonightLib }:
{ config, lib, ... }:

let
  cfg = config.tokyonight.delta;

  themeName = tokyonightLib.themeName cfg.flavor;
in
{
  options.tokyonight.delta = tokyonightLib.mkTokyonightOption { name = "delta"; };

  # delta reads its settings from the [delta] section of the git config,
  # so the theme is included into it
  config = lib.mkIf (cfg.enable && config.programs.delta.enable && config.programs.git.enable) {
    programs.git.includes = [
      { path = "${config.tokyonight.sources.delta}/share/delta/${themeName}.gitconfig"; }
    ];
  };
}
