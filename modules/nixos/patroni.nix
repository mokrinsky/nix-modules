{ modules }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.services.patroni;
  inherit (config.networking) hostName;
  defaultUser = "patroni";
  defaultGroup = "patroni";
  format = pkgs.formats.yaml { };

  configFileName = "patroni-${cfg.settings.scope}-${cfg.settings.name}.yaml";
  # Typed options default to null when unset; drop them from the YAML. Unset
  # authentication roles are dropped entirely: an empty `rewind: {}` would make
  # Patroni connect without a user instead of falling back to the superuser.
  finalSettings =
    let
      settings = lib.filterAttrsRecursive (_: v: v != null) cfg.settings;
      authentication = lib.filterAttrs (_: v: v != { }) settings.postgresql.authentication;
    in
    settings
    // {
      postgresql =
        builtins.removeAttrs settings.postgresql [ "authentication" ]
        // lib.optionalAttrs (authentication != { }) { inherit authentication; };
    };
  configFile = format.generate configFileName finalSettings;

  environmentFiles = lib.filterAttrs (_: v: v != null) cfg.environmentFiles;

  consulModule = types.submodule {
    freeformType = format.type;

    options = {
      url = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "https://consul.example.com:8501";
        description = "Consul agent URL as `http(s)://host:port`, an alternative to `host`/`port`/`scheme`.";
      };

      token = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Consul ACL token. Refused here; pass `PATRONI_CONSUL_TOKEN` via {option}`services.patroni.environmentFiles`.";
      };

      register_service = mkOption {
        type = types.nullOr types.bool;
        default = null;
        example = true;
        description = "Whether to register a Consul service named after `scope`, tagged with the node role.";
      };
    };
  };

  authRoles = {
    superuser = {
      env = "SUPERUSER";
      purpose = "the PostgreSQL superuser";
      defaultUser = "postgres";
    };
    replication = {
      env = "REPLICATION";
      purpose = "the replication role";
      defaultUser = "replicator";
    };
    rewind = {
      env = "REWIND";
      purpose = "the `pg_rewind` role (falls back to the superuser)";
      defaultUser = "rewind_user";
    };
  };

  mkAuthRole =
    role:
    {
      env,
      purpose,
      defaultUser,
    }:
    mkOption {
      description = "Credentials for ${purpose}.";
      default = { };
      type = types.submodule {
        freeformType = format.type;
        options = {
          username = mkOption {
            type = types.nullOr types.str;
            default = null;
            example = defaultUser;
            description = "Name of the ${role} role.";
          };
          password = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Password of the ${role} role. Refused here; pass `PATRONI_${env}_PASSWORD` via {option}`services.patroni.environmentFiles`.";
          };
        };
      };
    };

  settingsModule = types.submodule (
    { config, ... }:
    {
      freeformType = format.type;

      options = {
        scope = mkOption {
          type = types.str;
          example = "cluster1";
          description = "Cluster name.";
        };

        name = mkOption {
          type = types.str;
          default = hostName;
          defaultText = lib.literalExpression "config.networking.hostName";
          example = "node1";
          description = "Name of this node. Must be unique within the cluster.";
        };

        namespace = mkOption {
          type = types.str;
          default = "/service";
          description = "Path within the configuration store where Patroni keeps cluster information.";
        };

        restapi = mkOption {
          description = "Patroni REST API settings.";
          default = { };
          type = types.submodule (
            { config, ... }:
            {
              freeformType = format.type;
              options = {
                connect_address = mkOption {
                  type = types.str;
                  example = "192.168.1.1:8008";
                  description = "`host:port` other nodes and clients use to reach this node's REST API.";
                };
                listen = mkOption {
                  type = types.str;
                  default = config.connect_address;
                  defaultText = lib.literalExpression "connect_address";
                  example = "0.0.0.0:8008";
                  description = "`host:port` the REST API listens on.";
                };
              };
            }
          );
        };

        postgresql = mkOption {
          description = "PostgreSQL settings managed by Patroni.";
          default = { };
          type = types.submodule (
            { config, ... }:
            {
              freeformType = format.type;
              options = {
                connect_address = mkOption {
                  type = types.str;
                  example = "192.168.1.1:5432";
                  description = "`host:port` other nodes and clients use to reach this node's PostgreSQL.";
                };
                listen = mkOption {
                  type = types.str;
                  default = config.connect_address;
                  defaultText = lib.literalExpression "connect_address";
                  example = "0.0.0.0:5432";
                  description = "`host:port` (or a comma-separated list of hosts and a port) PostgreSQL listens on.";
                };
                data_dir = mkOption {
                  type = types.path;
                  default = "/var/lib/postgresql/${cfg.postgresqlPackage.psqlSchema}";
                  defaultText = lib.literalExpression ''"/var/lib/postgresql/''${config.services.patroni.postgresqlPackage.psqlSchema}"'';
                  description = "PostgreSQL data directory. Created automatically only when left at the default.";
                };
                bin_dir = mkOption {
                  type = types.path;
                  default = "${cfg.postgresqlPackage}/bin";
                  defaultText = lib.literalExpression ''"''${config.services.patroni.postgresqlPackage}/bin"'';
                  description = "Directory with PostgreSQL binaries.";
                };
                pgpass = mkOption {
                  type = types.path;
                  default = "${cfg.dataDir}/pgpass";
                  defaultText = lib.literalExpression ''"''${config.services.patroni.dataDir}/pgpass"'';
                  description = "Path of the pgpass file Patroni writes.";
                };
                authentication = mkOption {
                  description = "Roles Patroni uses to connect to PostgreSQL. Extra keys like `sslmode` are allowed per role.";
                  default = { };
                  type = types.submodule {
                    freeformType = format.type;
                    options = lib.mapAttrs mkAuthRole authRoles;
                  };
                };
                pg_hba = mkOption {
                  type = types.nullOr (types.listOf types.str);
                  default = null;
                  example = [
                    "local all all peer"
                    "host replication replicator 10.0.0.0/24 scram-sha-256"
                    "host all all 0.0.0.0/0 scram-sha-256"
                  ];
                  description = "Lines Patroni writes to {file}`pg_hba.conf`, replacing its contents.";
                };
              };
            }
          );
        };

        consul = mkOption {
          type = types.nullOr consulModule;
          default = null;
          example = {
            host = "127.0.0.1:8500";
            register_service = true;
          };
          description = "Consul DCS settings; set (even to `{ }`) to use Consul.";
        };
      };
    }
  );
in
{
  # Replaces the nixpkgs module of the same name.
  disabledModules = [ "services/cluster/patroni/default.nix" ];

  options.services.patroni = {
    enable = lib.mkEnableOption "Patroni";

    package = lib.mkPackageOption pkgs "patroni" { };

    postgresqlPackage = mkOption {
      type = types.package;
      example = lib.literalExpression "pkgs.postgresql_18";
      description = "PostgreSQL package to use, e.g. with extensions via `withPackages`.";
    };

    user = mkOption {
      type = types.str;
      default = defaultUser;
      example = "postgres";
      description = "User to run Patroni as. Created automatically if left at the default.";
    };

    group = mkOption {
      type = types.str;
      default = defaultGroup;
      example = "postgres";
      description = "Group to run Patroni as. Created automatically if left at the default.";
    };

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/patroni";
      description = "Folder where Patroni data is written, including the pgpass file.";
    };

    softwareWatchdog = mkOption {
      type = types.bool;
      default = false;
      description = "Whether to use the Linux software watchdog (`softdog`).";
    };

    settings = mkOption {
      type = settingsModule;
      example = lib.literalExpression ''
        {
          scope = "cluster1";
          restapi.connect_address = "192.168.1.1:8008";
          postgresql = {
            connect_address = "192.168.1.1:5432";
            parameters.unix_socket_directories = "/tmp";
          };
          consul = {
            host = "127.0.0.1:8500";
            register_service = true;
          };
          bootstrap.initdb = [
            "encoding=UTF-8"
            "data-checksums"
          ];
        }
      '';
      description = ''
        Patroni configuration, see the [documentation](https://patroni.readthedocs.io/en/latest/yaml_configuration.html).
        `null` values are omitted.
      '';
    };

    environmentFiles = mkOption {
      type =
        with types;
        attrsOf (
          nullOr (oneOf [
            str
            path
            package
          ])
        );
      default = { };
      example = {
        PATRONI_REPLICATION_PASSWORD = "/secret/file";
        PATRONI_SUPERUSER_PASSWORD = "/secret/file";
        PATRONI_CONSUL_TOKEN = "/secret/consul-token";
      };
      description = ''
        Environment variables whose values are read from files, for secrets.
        Passed via systemd `LoadCredential=`, so they need not be readable by the service user.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions =
      lib.mapAttrsToList (role: { env, ... }: {
        assertion = cfg.settings.postgresql.authentication.${role}.password == null;
        message = ''
          services.patroni.settings.postgresql.authentication.${role}.password must not be set:
          it would be written to the world-readable Nix store. Put the password in a file
          and pass it via
            services.patroni.environmentFiles.PATRONI_${env}_PASSWORD = "/path/to/password";
        '';
      }) authRoles
      ++ [
        {
          assertion = cfg.settings.consul == null || cfg.settings.consul.token == null;
          message = ''
            services.patroni.settings.consul.token must not be set: it would be written
            to the world-readable Nix store. Put the token in a file and pass it via
              services.patroni.environmentFiles.PATRONI_CONSUL_TOKEN = "/path/to/token";
          '';
        }
        {
          assertion =
            !(
              config.services.postgresql.enable
              && cfg.settings.postgresql.data_dir == config.services.postgresql.dataDir
            );
          message = ''
            Both services.patroni and services.postgresql are enabled and
            services.patroni.settings.postgresql.data_dir == services.postgresql.dataDir
            Disable one or the other, or configure them to use different directories.
          '';
        }
      ];

    services.patroni.settings.watchdog = lib.mkIf cfg.softwareWatchdog {
      mode = lib.mkDefault "required";
      device = lib.mkDefault "/dev/watchdog";
      safety_margin = lib.mkDefault 5;
    };

    users = {
      users = lib.mkIf (cfg.user == defaultUser) {
        patroni = {
          inherit (cfg) group;
          isSystemUser = true;
        };
      };
      groups = lib.mkIf (cfg.group == defaultGroup) {
        patroni = { };
      };
    };

    systemd.services.patroni = {
      description = "Runners to orchestrate a high-availability PostgreSQL";

      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [
        "network-online.target"
        "consul.service"
      ];

      script = ''
        ${lib.concatMapStringsSep "\n" (name: ''export ${name}="$(< "$CREDENTIALS_DIRECTORY/${name}")"'') (
          lib.attrNames environmentFiles
        )}
        exec ${lib.getExe cfg.package} "$CREDENTIALS_DIRECTORY/config.yaml"
      '';

      serviceConfig = lib.mkMerge [
        {
          User = cfg.user;
          Group = cfg.group;
          LoadCredential = [
            "config.yaml:${configFile}"
          ]
          ++ lib.mapAttrsToList (name: path: "${name}:${path}") environmentFiles;
          Type = "simple";
          Restart = "on-failure";
          TimeoutSec = 30;
          ExecReload = "${pkgs.coreutils}/bin/kill -s HUP $MAINPID";
          KillMode = "process";
          RuntimeDirectory = "postgresql";
          RuntimeDirectoryMode = "0755";
        }
        (lib.mkIf
          (
            cfg.settings.postgresql.data_dir == "/var/lib/postgresql/${cfg.postgresqlPackage.psqlSchema}"
            && cfg.dataDir == "/var/lib/patroni"
          )
          {
            StateDirectory = "patroni postgresql postgresql/${cfg.postgresqlPackage.psqlSchema}";
            StateDirectoryMode = "0750";
          }
        )
      ];
    };

    boot.kernelModules = lib.mkIf cfg.softwareWatchdog [ "softdog" ];

    services.udev.extraRules = lib.mkIf cfg.softwareWatchdog ''
      KERNEL=="watchdog", OWNER="${cfg.user}", GROUP="${cfg.group}", MODE="0600"
    '';

    environment = {
      systemPackages = [
        cfg.package
        cfg.postgresqlPackage
      ];
    };

  };
}
