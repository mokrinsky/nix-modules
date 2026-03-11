{ modulesSelf, class }:
{ lib, ... }:
{
  imports = [
    (lib.modules.importApply ../global.nix {
      nixModules = import ./all-modules.nix;
      inherit modulesSelf class;
    })
  ];
}
