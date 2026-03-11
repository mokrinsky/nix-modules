# Prebuilt marksman from GitHub releases, instead of building it with the
# .NET SDK. The macOS binary is universal and only links system libraries, so
# it is used as is. The linux ones link glibc/libstdc++ and dlopen ICU and
# OpenSSL at runtime, so they are patched with autoPatchelfHook.
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  icu,
  openssl,
}:
let
  version = "2026-02-08";

  hashes = {
    linux-x64 = "sha256-vlCY6CEyGSacR/wNkWpm+jHOBgLslnR1xyImCqvyYIc=";
    linux-arm64 = "sha256-244SRSf3+ASOPmyRghucUu8XPZLAHkfSIb8TN6/ZYvs=";
    macos = "sha256-aoAcF7WsDbppeHxSgrOzvUFuZsliU/rgmNMRxrvRgzs=";
  };

  assets = {
    x86_64-linux = "linux-x64";
    aarch64-linux = "linux-arm64";
    aarch64-darwin = "macos";
  };

  inherit (stdenvNoCC.hostPlatform) system isLinux;
  asset = assets.${system} or (throw "marksman-bin: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "marksman-bin";
  inherit version;

  src = fetchurl {
    url = "https://github.com/artempyanykh/marksman/releases/download/${version}/marksman-${asset}";
    hash = hashes.${asset};
  };

  dontUnpack = true;
  # the macOS binary is ad-hoc signed, modifying it breaks the signature;
  # stripping would also drop the bundled .NET payload
  dontStrip = true;

  nativeBuildInputs = lib.optionals isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals isLinux [ stdenv.cc.cc.lib ];
  # dlopen'ed by the .NET runtime, added to the RPATH
  runtimeDependencies = lib.optionals isLinux [
    icu
    openssl
  ];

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

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Language Server for Markdown (prebuilt binary)";
    homepage = "https://github.com/artempyanykh/marksman";
    changelog = "https://github.com/artempyanykh/marksman/releases/tag/${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames assets;
    mainProgram = "marksman";
  };
}
