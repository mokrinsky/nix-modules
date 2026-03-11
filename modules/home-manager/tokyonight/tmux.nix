{ tokyonightLib }:
{ config, lib, ... }:

let
  cfg = config.tokyonight.tmux;
in
{
  options.tokyonight.tmux = tokyonightLib.mkTokyonightOption { name = "tmux"; } // {
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = ''
        set -g @tokyonight_host 'on'
        set -g @tokyonight_date_time '%H:%M'
        set -g @tokyonight_directory 'on'
      '';
      description = ''
        Additional configuration for the Tokyo Night tmux plugin.

        The plugin is based on rose-pine/tmux, its options are the same with
        the `@rose_pine_` prefix replaced by `@tokyonight_`, see
        <https://github.com/rose-pine/tmux#configuration>.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && config.programs.tmux.enable) {
    programs.tmux.plugins = [
      {
        plugin = config.tokyonight.sources.tmux;
        extraConfig = ''
          set -g @tokyonight_variant '${cfg.flavor}'
        ''
        + cfg.extraConfig;
      }
    ];
  };
}
