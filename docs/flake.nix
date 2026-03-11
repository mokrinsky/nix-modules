{
  inputs = {
    nix-modules = {
      url = "path:../.";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-modules,
      home-manager,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      forAllSystems = lib.genAttrs lib.systems.flakeExposed;
    in
    {
      packages = forAllSystems (system: rec {
        docs = nixpkgs.legacyPackages.${system}.callPackage ./package.nix {
          inherit nix-modules home-manager;
        };
        default = docs;
      });

      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          docs = self.packages.${system}.docs;
        in
        rec {
          # nix run ./docs -- [-p PORT] [--open]
          serve = {
            type = "app";
            program = lib.getExe (
              pkgs.writeShellApplication {
                name = "serve-docs";
                runtimeInputs = [ pkgs.simple-http-server ];
                text = ''
                  exec simple-http-server \
                    --ip 127.0.0.1 \
                    --index \
                    --nocache \
                    "$@" \
                    ${docs}
                '';
              }
            );
          };
          default = serve;
        }
      );
    };
}
