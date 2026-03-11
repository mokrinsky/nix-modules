{ rosePineLib }:
{ config, lib, ... }:

let
  cfg = config.rose-pine.atuin;

  themeName = "rose-pine" + lib.optionalString (cfg.flavor != "main") "-${cfg.flavor}";
in
{
  options.rose-pine.atuin = rosePineLib.mkRosePineOption { name = "atuin"; };

  config = lib.mkIf (cfg.enable && config.programs.atuin.enable) {
    # not via programs.atuin.themes: it treats a string as the theme contents,
    # and a store path from a package is a string
    xdg.configFile."atuin/themes/${themeName}.toml".source =
      "${config.rose-pine.sources.atuin}/share/atuin/themes/${themeName}.toml";

    programs.atuin.settings.theme.name = themeName;
  };
}
