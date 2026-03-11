{ modules }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) mkOption types;

  cfg = config.rose-pine;

  rosePineLib = {
    types.flavor = types.enum [
      "main"
      "moon"
      "dawn"
    ];

    # Per-application options: `enable` and `flavor` fall back to the
    # global `rose-pine.enable` / `rose-pine.flavor` unless overridden.
    mkRosePineOption =
      { name }:
      {
        enable = lib.mkEnableOption "Rosé Pine theme for ${name}" // {
          default = cfg.enable;
          defaultText = lib.literalExpression "config.rose-pine.enable";
        };

        flavor = mkOption {
          type = rosePineLib.types.flavor;
          default = cfg.flavor;
          defaultText = lib.literalExpression "config.rose-pine.flavor";
          description = "Rosé Pine flavor for ${name}.";
        };
      };

    # main -> "", moon -> " Moon", dawn -> " Dawn"
    flavorSuffix =
      flavor:
      lib.optionalString (flavor != "main")
        " ${lib.toUpper (lib.substring 0 1 flavor)}${lib.substring 1 (-1) flavor}";
  };

  defaultSources =
    let
      packages = import "${modules}/default.nix" { inherit pkgs; };
    in
    {
      atuin = packages.rose-pine-atuin;
      bat = packages.rose-pine-tm-theme;
      eza = packages.rose-pine-eza;
      fish = packages.rose-pine-fish;
      tmux = packages.rose-pine-tmux;
    };
in
{
  imports = map (file: lib.modules.importApply file { inherit rosePineLib; }) [
    ./atuin.nix
    ./bat.nix
    ./eza.nix
    ./fish.nix
    ./ghostty.nix
    ./tmux.nix
  ];

  options.rose-pine = {
    enable = lib.mkEnableOption "Rosé Pine theme for all supported applications";

    flavor = mkOption {
      type = rosePineLib.types.flavor;
      default = "main";
      description = "Global Rosé Pine flavor.";
    };

    sources = mkOption {
      type = types.lazyAttrsOf types.raw;
      default = defaultSources;
      defaultText = lib.literalExpression "{ atuin = ...; bat = ...; eza = ...; fish = ...; tmux = ...; }";
      # merge with defaults, so overriding a single source keeps the others
      apply = lib.recursiveUpdate defaultSources;
      description = "Packages with Rosé Pine ports used by the application modules.";
    };
  };
}
