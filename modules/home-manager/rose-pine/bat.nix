{ rosePineLib }:
{ config, lib, ... }:

let
  cfg = config.rose-pine.bat;

  themeName = flavor: "rose-pine" + lib.optionalString (flavor != "main") "-${flavor}";

  flavors = lib.unique ([ cfg.flavor ] ++ lib.optional (cfg.lightFlavor != null) cfg.lightFlavor);
in
{
  options.rose-pine.bat = rosePineLib.mkRosePineOption { name = "bat"; } // {
    lightFlavor = lib.mkOption {
      type = lib.types.nullOr rosePineLib.types.flavor;
      default = null;
      example = "dawn";
      description = ''
        Flavor used when the terminal has a light background. When `null`,
        {option}`rose-pine.bat.flavor` is always used.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && config.programs.bat.enable) {
    programs.bat = {
      themes = lib.genAttrs (map themeName flavors) (name: {
        src = config.rose-pine.sources.bat;
        file = "share/tmTheme/${name}.tmTheme";
      });

      config =
        if cfg.lightFlavor == null then
          { theme = themeName cfg.flavor; }
        else
          {
            theme = "auto";
            theme-dark = themeName cfg.flavor;
            theme-light = themeName cfg.lightFlavor;
          };
    };
  };
}
