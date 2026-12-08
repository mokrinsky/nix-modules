# Prebuilt hadolint from GitHub releases, instead of building the Haskell
# sources. The linux binaries are static and the macOS ones only link system
# libraries, so they are used as is.
{
  lib,
  stdenvNoCC,
  fetchurl,
  nix-update-script,
}:
let
  version = "2.16.1";
in
stdenvNoCC.mkDerivation {
  pname = "hadolint-bin";
  inherit version;

  src = fetchurl {
    url = "https://github.com/hadolint/hadolint/releases/download/v${version}/hadolint-macos-arm64";
    hash = "sha256-nARTm9DrYwawe7QkMQE93CCZ89PiNjRJ3xFwkAjWFxI=";
  };

  dontUnpack = true;
  # the macOS binaries are ad-hoc signed, modifying them breaks the signature
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/hadolint
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/hadolint --version | grep -F ${version}
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Dockerfile linter, validate inline bash, written in Haskell (prebuilt binary)";
    homepage = "https://github.com/hadolint/hadolint";
    changelog = "https://github.com/hadolint/hadolint/releases/tag/v${version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.platforms.darwin;
    mainProgram = "hadolint";
  };
}
