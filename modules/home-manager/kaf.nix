{ modules }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.kaf;
  yamlFormat = pkgs.formats.yaml { };
  inherit (lib) mkIf mkOption types;

  configPath = ".kaf/config";

  kafExe = if cfg.package != null then lib.getExe cfg.package else "kaf";

  clusterModule = types.submodule (
    { name, ... }:
    {
      freeformType = yamlFormat.type;

      options = {
        name = mkOption {
          type = types.str;
          default = name;
          description = "Name of the cluster. Defaults to the attribute name.";
        };

        brokers = mkOption {
          type = types.listOf types.str;
          example = [ "localhost:9092" ];
          description = "List of Kafka brokers.";
        };
      };
    }
  );

  kafConfig = {
    current-cluster = cfg.currentCluster;
    clusters = lib.attrValues cfg.clusters;
  }
  // cfg.extraSettings;

  configFile = yamlFormat.generate "kaf-config" kafConfig;
in
{
  options.programs.kaf = {
    enable = lib.mkEnableOption "kaf, a modern CLI for Apache Kafka";

    package = lib.mkPackageOption pkgs "kaf" { nullable = true; };

    enableBashIntegration = lib.hm.shell.mkBashIntegrationOption {
      inherit config;
      extraDescription = "If enabled, this will load kaf completions in Bash.";
    };

    enableZshIntegration = lib.hm.shell.mkZshIntegrationOption {
      inherit config;
      extraDescription = "If enabled, this will load kaf completions in Zsh.";
    };

    enableFishIntegration = lib.hm.shell.mkFishIntegrationOption {
      inherit config;
      extraDescription = "If enabled, this will load kaf completions in Fish.";
    };

    currentCluster = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "local";
      description = "Name of the cluster selected by default.";
    };

    clusters = mkOption {
      type = types.attrsOf clusterModule;
      default = { };
      example = lib.literalExpression ''
        {
          local = {
            brokers = [ "localhost:9092" ];
          };
          prod = {
            version = "3.6.0";
            brokers = [ "kafka-1.example.com:9093" "kafka-2.example.com:9093" ];
            security-protocol = "SASL_SSL";
            SASL = {
              mechanism = "SCRAM-SHA-512";
              username = "user";
            };
            TLS = {
              cafile = "/etc/ssl/certs/ca.pem";
              insecure = false;
            };
            schema-registry-url = "https://schema-registry.example.com";
          };
        }
      '';
      description = ''
        Kafka clusters written to {file}`$HOME/.kaf/config`.

        Note that the configuration is stored in a world-readable Nix store,
        so avoid putting cleartext passwords or tokens here.

        See <https://github.com/birdayz/kaf/blob/master/examples/> for available settings.
      '';
    };

    extraSettings = mkOption {
      type = yamlFormat.type;
      default = { };
      description = "Extra top-level settings merged into {file}`$HOME/.kaf/config`.";
    };

    mutableConfig = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Whether to copy the configuration file instead of symlinking it
        from the Nix store.

        kaf writes to its configuration when switching clusters
        (`kaf config use-cluster`), which fails on a read-only symlink.
        When enabled, the file is overwritten on every activation, so
        manual changes will be lost.
      '';
    };
  };

  config = mkIf cfg.enable (
    lib.mkMerge [
      {
        assertions = [
          {
            assertion = cfg.currentCluster == null || cfg.clusters ? ${cfg.currentCluster};
            message = "programs.kaf.currentCluster must reference a cluster defined in programs.kaf.clusters.";
          }
        ];

        home.packages = mkIf (cfg.package != null) [ cfg.package ];

        programs.bash.initExtra = mkIf cfg.enableBashIntegration ''
          source <(${kafExe} completion bash)
        '';

        programs.zsh.initContent = mkIf cfg.enableZshIntegration ''
          source <(${kafExe} completion zsh)
        '';

        programs.fish.interactiveShellInit = mkIf cfg.enableFishIntegration ''
          ${kafExe} completion fish | source
        '';
      }

      (mkIf (cfg.clusters != { } && !cfg.mutableConfig) {
        home.file.${configPath}.source = configFile;
      })

      (mkIf (cfg.clusters != { } && cfg.mutableConfig) {
        home.activation.kafConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
          run mkdir -p ${lib.escapeShellArg "${config.home.homeDirectory}/.kaf"}
          run rm -f ${lib.escapeShellArg "${config.home.homeDirectory}/${configPath}"}
          run install -m 0600 ${configFile} ${lib.escapeShellArg "${config.home.homeDirectory}/${configPath}"}
        '';
      })
    ]
  );
}
