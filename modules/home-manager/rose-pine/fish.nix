{ rosePineLib }:
{ config, lib, ... }:

let
  cfg = config.rose-pine.fish;
  enable = cfg.enable && config.programs.fish.enable;

  themeName = "Rosé Pine${rosePineLib.flavorSuffix cfg.flavor}" + lib.optionalString cfg.auto " Auto";
in
{
  options.rose-pine.fish = rosePineLib.mkRosePineOption { name = "fish"; } // {
    auto = lib.mkEnableOption ''
      the color-theme-aware variant, which switches to Dawn when the
      terminal reports a light background
    '';
  };

  config = lib.mkIf enable {
    assertions = [
      {
        assertion = !(cfg.auto && cfg.flavor == "dawn");
        message = "rose-pine.fish.auto requires a dark flavor (main or moon), Dawn is used as the light variant.";
      }
    ];

    # fish only reads themes from $__fish_config_dir/themes
    xdg.configFile."fish/themes/${themeName}.theme".source =
      "${config.rose-pine.sources.fish}/share/fish/themes/${themeName}.theme";

    programs.fish.interactiveShellInit = ''
      fish_config theme choose "${themeName}"
    '';
  };
}
