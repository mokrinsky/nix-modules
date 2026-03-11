{ rosePineLib }:
{ config, lib, ... }:

let
  cfg = config.rose-pine.ghostty;

  themeName = flavor: "Rose Pine${rosePineLib.flavorSuffix flavor}";
in
{
  options.rose-pine.ghostty = rosePineLib.mkRosePineOption { name = "ghostty"; } // {
    lightFlavor = lib.mkOption {
      type = lib.types.nullOr rosePineLib.types.flavor;
      default = null;
      example = "dawn";
      description = ''
        Flavor used when the system is in light mode. When `null`,
        {option}`rose-pine.ghostty.flavor` is used regardless of the system appearance.
      '';
    };
  };

  # ghostty ships Rosé Pine themes, so only the setting is needed
  config = lib.mkIf (cfg.enable && config.programs.ghostty.enable) {
    programs.ghostty.settings.theme =
      if cfg.lightFlavor == null then
        themeName cfg.flavor
      else
        "dark:${themeName cfg.flavor},light:${themeName cfg.lightFlavor}";
  };
}
