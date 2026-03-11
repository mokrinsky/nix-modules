{
  nixModules,
  modulesSelf,
  class,
}:
{ lib, config, ... }:
let
  inherit (lib) flip mkIf mkEnableOption;
  inherit (lib.modules) importApply;

  importApplySelf = map (flip importApply { modules = modulesSelf; });
in
{
  options.modules.cache.enable = mkEnableOption "modules cache";

  imports = importApplySelf nixModules;

  config = lib.optionalAttrs (class != "flake") {
    nix.settings = mkIf config.modules.cache.enable {
      substituters = [ "https://cache.mokrinsky.com/cache" ];
      trusted-public-keys = [ "cache:ZBGAR2HtbyA18w3FPfXx6iV/M4mjvUBVys9hRlVlxrU=" ];
    };
  };
}
