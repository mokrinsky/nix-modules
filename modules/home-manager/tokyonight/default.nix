{ modules }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) mkOption types;

  cfg = config.tokyonight;

  tokyonightLib = {
    types.flavor = types.enum [
      "night"
      "storm"
      "moon"
      "day"
    ];

    # Per-application options: `enable` and `flavor` fall back to the
    # global `tokyonight.enable` / `tokyonight.flavor` unless overridden.
    mkTokyonightOption =
      { name }:
      {
        enable = lib.mkEnableOption "Tokyo Night theme for ${name}" // {
          default = cfg.enable;
          defaultText = lib.literalExpression "config.tokyonight.enable";
        };

        flavor = mkOption {
          type = tokyonightLib.types.flavor;
          default = cfg.flavor;
          defaultText = lib.literalExpression "config.tokyonight.flavor";
          description = "Tokyo Night flavor for ${name}.";
        };
      };

    # night -> "tokyonight_night"
    themeName = flavor: "tokyonight_${flavor}";
  };

  defaultSources =
    let
      packages = import "${modules}/default.nix" { inherit pkgs; };
    in
    {
      btop = packages.tokyonight-btop;
      delta = packages.tokyonight-delta;
      eza = packages.tokyonight-eza;
      fish = packages.tokyonight-fish;
      ghostty = packages.tokyonight-ghostty;
      tmux = packages.tokyonight-tmux;
    };
in
{
  imports = map (file: lib.modules.importApply file { inherit tokyonightLib; }) [
    ./btop.nix
    ./delta.nix
    ./eza.nix
    ./fish.nix
    ./ghostty.nix
    ./tmux.nix
  ];

  options.tokyonight = {
    enable = lib.mkEnableOption "Tokyo Night theme for all supported applications";

    flavor = mkOption {
      type = tokyonightLib.types.flavor;
      default = "night";
      description = "Global Tokyo Night flavor.";
    };

    sources = mkOption {
      type = types.lazyAttrsOf types.raw;
      default = defaultSources;
      defaultText = lib.literalExpression "{ btop = ...; delta = ...; eza = ...; fish = ...; ghostty = ...; tmux = ...; }";
      # merge with defaults, so overriding a single source keeps the others
      apply = lib.recursiveUpdate defaultSources;
      description = "Packages with Tokyo Night ports used by the application modules.";
    };
  };
}
