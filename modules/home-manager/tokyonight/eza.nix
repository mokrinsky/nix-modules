{ tokyonightLib }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.tokyonight.eza;

  themeName = tokyonightLib.themeName cfg.flavor;
in
{
  options.tokyonight.eza = tokyonightLib.mkTokyonightOption { name = "eza"; };

  config = lib.mkIf (cfg.enable && config.programs.eza.enable) {
    # programs.eza.theme only accepts an attrset, so link the file directly
    xdg.configFile."eza/theme.yml".source =
      "${config.tokyonight.sources.eza}/share/eza/${themeName}.yml";

    # on macOS eza looks in ~/Library/Application Support/eza and ignores
    # XDG_CONFIG_HOME, so point it to the XDG directory explicitly
    home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      EZA_CONFIG_DIR = "${config.xdg.configHome}/eza";
    };
  };
}
