{ tokyonightLib }:
{ config, lib, ... }:

let
  cfg = config.tokyonight.btop;

  themeName = tokyonightLib.themeName cfg.flavor;
in
{
  options.tokyonight.btop = tokyonightLib.mkTokyonightOption { name = "btop"; };

  config = lib.mkIf (cfg.enable && config.programs.btop.enable) {
    # not via programs.btop.themes: it treats a string as the theme contents,
    # and a store path from a package is a string
    xdg.configFile."btop/themes/${themeName}.theme".source =
      "${config.tokyonight.sources.btop}/share/btop/themes/${themeName}.theme";

    programs.btop.settings.color_theme = themeName;
  };
}
