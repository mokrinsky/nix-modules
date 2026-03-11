{ tokyonightLib }:
{ config, lib, ... }:

let
  cfg = config.tokyonight.fish;

  themeName = tokyonightLib.themeName cfg.flavor;
in
{
  options.tokyonight.fish = tokyonightLib.mkTokyonightOption { name = "fish"; };

  config = lib.mkIf (cfg.enable && config.programs.fish.enable) {
    # fish only reads themes from $__fish_config_dir/themes
    xdg.configFile."fish/themes/${themeName}.theme".source =
      "${config.tokyonight.sources.fish}/share/fish/themes/${themeName}.theme";

    programs.fish.interactiveShellInit = ''
      fish_config theme choose "${themeName}"
    '';
  };
}
