# Prebuilt hadolint from GitHub releases, instead of building the Haskell
# sources. The linux binaries are static and the macOS ones only link system
# libraries, so they are used as is.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:
let
  version = "2.15.1";

  hashes = {
    linux-x86_64 = "sha256-xxh9uU7u7KlWUZpq8XGtwxRTlBoed3lh9uaA9pfIxQc=";
    macos-arm64 = "sha256-XAnzIT+OQEBqvgSCM9mF7r7zNtSmogAhvkf622z0gKI=";
  };

  assets = {
    x86_64-linux = "linux-x86_64";
    aarch64-darwin = "macos-arm64";
  };

  inherit (stdenvNoCC.hostPlatform) system;
  asset = assets.${system} or (throw "hadolint-bin: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "hadolint-bin";
  inherit version;

  src = fetchurl {
    url = "https://github.com/hadolint/hadolint/releases/download/v${version}/hadolint-${asset}";
    hash = hashes.${asset};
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

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Dockerfile linter, validate inline bash, written in Haskell (prebuilt binary)";
    homepage = "https://github.com/hadolint/hadolint";
    changelog = "https://github.com/hadolint/hadolint/releases/tag/v${version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames assets;
    mainProgram = "hadolint";
  };
}
