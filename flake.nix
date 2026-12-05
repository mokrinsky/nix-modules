{
  inputs = { };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      devSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      mkModule =
        {
          name ? "default",
          class,
          file,
        }:
        {
          _class = class;
          _file = "${self.outPath}/flake.nix#${class}Modules.${name}";

          imports = [
            (import file {
              modulesSelf = self;
              inherit class;
            })
          ];
        };
      forAllSystems =
        systems: fn:
        lib.genAttrs systems (
          system:
          fn (
            import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            }
          )
        );
    in
    {
      packages = forAllSystems devSystems (
        pkgs:
        lib.filterAttrs (
          _: pkg:
          let
            isDerivation = lib.isDerivation pkg;
            availableOnHost = lib.meta.availableOn pkgs.stdenv.hostPlatform pkg;
            isBroken = pkg.meta.broken or false;
          in
          isDerivation && !isBroken && availableOnHost
        ) self.legacyPackages.${pkgs.stdenv.hostPlatform.system}
      );

      # a raw unfilted scope of packages
      legacyPackages = forAllSystems devSystems (pkgs: import ./default.nix { inherit pkgs; });
      overlays.default = _: prev: import ./default.nix { pkgs = prev; };

      # taken from
      # https://github.com/tgirlcloud/pkgs/blob/dd88004502e2d752622434601188d98927e172da/flake.nix#L83
      apps = forAllSystems devSystems (pkgs: {
        update = {
          type = "app";
          program = lib.getExe (
            pkgs.writeShellApplication {
              name = "update";

              text =
                "export NIXPKGS_ALLOW_UNSUPPORTED_SYSTEM=1\n"
                + lib.concatStringsSep "\n" (
                  lib.mapAttrsToList (
                    name: pkg:
                    if pkg ? updateScript && (lib.isList pkg.updateScript) then
                      lib.escapeShellArgs (
                        if (lib.match "nix-update|.*/nix-update" (lib.head pkg.updateScript) != null) then
                          pkg.updateScript
                          ++ [
                            "--commit"
                            name
                          ]
                        else
                          pkg.updateScript
                      )
                    else if pkg ? updateScript && lib.isPath pkg.updateScript then
                      ''"$(git rev-parse --show-toplevel)"${lib.escapeShellArg (lib.removePrefix (toString self) (toString pkg.updateScript))} git''
                    else if pkg ? updateScript then
                      "${toString pkg.updateScript} git"
                    else
                      "# no update script for ${name}"
                  ) self.legacyPackages.${pkgs.stdenv.hostPlatform.system}
                );
            }
          );
        };
      });
      flakeModules.default = mkModule {
        class = "flake";
        file = ./modules/flake;
      };
      nixosModules.default = mkModule {
        class = "nixos";
        file = ./modules/nixos;
      };
      darwinModules.default = mkModule {
        class = "darwin";
        file = ./modules/darwin;
      };
      homeManagerModules.default = mkModule {
        class = "homeManager";
        file = ./modules/home-manager;
      };
    };
}
