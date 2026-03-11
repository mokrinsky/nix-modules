{ tokyonightLib }:
{ config, lib, ... }:

let
  cfg = config.tokyonight.ghostty;

  inherit (tokyonightLib) themeName;

  flavors = lib.unique ([ cfg.flavor ] ++ lib.optional (cfg.lightFlavor != null) cfg.lightFlavor);
in
{
  options.tokyonight.ghostty = tokyonightLib.mkTokyonightOption { name = "ghostty"; } // {
    lightFlavor = lib.mkOption {
      type = lib.types.nullOr tokyonightLib.types.flavor;
      default = null;
      example = "day";
      description = ''
        Flavor used when the system is in light mode. When `null`,
        {option}`tokyonight.ghostty.flavor` is used regardless of the system appearance.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && config.programs.ghostty.enable) {
    # not via programs.ghostty.themes: it takes the theme as an attrset;
    # user themes take precedence over the ones bundled with ghostty
    xdg.configFile = lib.listToAttrs (
      map (
        flavor:
        lib.nameValuePair "ghostty/themes/${themeName flavor}" {
          source = "${config.tokyonight.sources.ghostty}/share/ghostty/themes/${themeName flavor}";
        }
      ) flavors
    );

    programs.ghostty.settings.theme =
      if cfg.lightFlavor == null then
        themeName cfg.flavor
      else
        "dark:${themeName cfg.flavor},light:${themeName cfg.lightFlavor}";
  };
}
