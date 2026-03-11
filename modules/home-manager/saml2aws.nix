{ modules }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.saml2aws;
  iniFormat = pkgs.formats.ini { };
  inherit (lib) mkIf mkOption types;
in
{
  options.programs.saml2aws = {
    enable = lib.mkEnableOption "saml2aws CLI tool";

    package = lib.mkPackageOption pkgs "saml2aws" {
      default = "saml2aws";
      nullable = true;
    };

    extraPackages = mkOption {
      type = types.listOf types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.chromium ]";
      description = ''
        Extra packages added to {env}`PATH` when saml2aws runs,
        e.g. a browser for the `Browser` provider or tools used by
        `credential_process`. They are not installed into the profile.
      '';
    };

    enableBashIntegration = lib.hm.shell.mkBashIntegrationOption {
      inherit config;
    };

    enableZshIntegration = lib.hm.shell.mkZshIntegrationOption {
      inherit config;
    };

    enableFishIntegration = lib.hm.shell.mkFishIntegrationOption {
      inherit config;
      extraDescription = ''
        saml2aws can't generate fish completions itself, so this installs
        <https://github.com/ManoManoTech/saml2aws-fish-completions>.
      '';
    };

    configLocation = mkOption {
      default = "${config.home.homeDirectory}/.saml2aws";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/.saml2aws"'';
      type = types.str;
      example = lib.literalExpression ''
        ''${config.home.homeDirectory}/.config/.saml2aws
      '';
      description = ''
        Path to the saml2aws configuration file, exported as
        {env}`SAML2AWS_CONFIGFILE`.
      '';
    };

    credentials = mkOption {
      type = types.submodule { freeformType = iniFormat.type; };
      default = { };
      example = lib.literalExpression ''
        {
          "default" = {
            "credential_process" = "''${pkgs.pass}/bin/pass show aws";
          };
        };
      '';
      description = ''
        Configuration written to {file}`$HOME/.aws/credentials`.

        For security reasons, never store cleartext passwords here.
        We recommend that you use `credential_process` option to retrieve
        the IAM credentials from your favorite password manager during runtime,
        or use AWS IAM Identity Center to get short-term credentials.

        See <https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-authentication.html>.
      '';
    };
  };

  config =
    let
      configHome = "${cfg.configLocation}";
      fishCompletions = (import "${modules}/default.nix" { inherit pkgs; }).saml2aws-fish-completions;
      finalPackage =
        if cfg.package == null || cfg.extraPackages == [ ] then
          cfg.package
        else
          pkgs.symlinkJoin {
            name = "saml2aws-wrapped-${cfg.package.version}";
            paths = [ cfg.package ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/saml2aws \
                --prefix PATH : ${lib.makeBinPath cfg.extraPackages}
            '';
            passthru.unwrapped = cfg.package;
            meta = cfg.package.meta // {
              mainProgram = "saml2aws";
            };
          };
    in
    mkIf cfg.enable {
      assertions = [
        {
          assertion = cfg.extraPackages == [ ] || cfg.package != null;
          message = "programs.saml2aws.extraPackages requires programs.saml2aws.package to be set, there is nothing to wrap otherwise.";
        }
      ];

      home = {
        packages = mkIf (finalPackage != null) [ finalPackage ];

        sessionVariables.SAML2AWS_CONFIGFILE = configHome;

        file."${cfg.configLocation}" = mkIf (cfg.credentials != { }) {
          source = iniFormat.generate "aws-credentials-${config.home.username}" cfg.credentials;
        };
      };

      programs.bash.initExtra = mkIf (cfg.enableBashIntegration && finalPackage != null) ''
        eval "$(${lib.getExe finalPackage} --completion-script-bash)"
      '';

      programs.zsh.initContent = mkIf (cfg.enableZshIntegration && finalPackage != null) ''
        eval "$(${lib.getExe finalPackage} --completion-script-zsh)"
      '';

      xdg.configFile."fish/completions/saml2aws.fish" =
        mkIf (cfg.enableFishIntegration && config.programs.fish.enable)
          {
            source = "${fishCompletions}/share/fish/vendor_completions.d/saml2aws.fish";
          };
    };
}
