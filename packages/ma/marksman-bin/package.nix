{
  lib,
  stdenvNoCC,
  fetchurl,
  nix-update-script,
}:
let
  version = "2026-02-08";
in
stdenvNoCC.mkDerivation {
  pname = "marksman-bin";
  inherit version;

  src = fetchurl {
    url = "https://github.com/artempyanykh/marksman/releases/download/${version}/marksman-macos";
    hash = "sha256-aoAcF7WsDbppeHxSgrOzvUFuZsliU/rgmNMRxrvRgzs=";
  };

  dontUnpack = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/marksman
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/marksman --version | grep -F ${version}
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Language Server for Markdown (prebuilt binary)";
    homepage = "https://github.com/artempyanykh/marksman";
    changelog = "https://github.com/artempyanykh/marksman/releases/tag/${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.platforms.darwin;
    mainProgram = "marksman";
  };
}
