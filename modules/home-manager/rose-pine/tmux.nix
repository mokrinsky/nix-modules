{ rosePineLib }:
{ config, lib, ... }:

let
  cfg = config.rose-pine.tmux;
in
{
  options.rose-pine.tmux = rosePineLib.mkRosePineOption { name = "tmux"; } // {
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = ''
        set -g @rose_pine_bar_bg_disable 'on'
        set -g @rose_pine_show_current_program 'on'
      '';
      description = ''
        Additional configuration for the Rosé Pine tmux plugin.

        See <https://github.com/rose-pine/tmux#configuration> for available options.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && config.programs.tmux.enable) {
    programs.tmux.plugins = [
      {
        plugin = config.rose-pine.sources.tmux;
        extraConfig = ''
          set -g @rose_pine_variant '${cfg.flavor}'
        ''
        + cfg.extraConfig;
      }
    ];
  };
}
