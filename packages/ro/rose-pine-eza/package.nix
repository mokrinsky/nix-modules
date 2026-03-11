{
  stdenvNoCC,
  fetchFromGitHub,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation {
  pname = "rose-pine-eza";
  version = "0-unstable-2026-08-19";

  src = fetchFromGitHub {
    owner = "rose-pine";
    repo = "eza";
    rev = "ffd796b8265cc6395231f4ad663e6749f34fc897";
    hash = "sha256-UNdszLPp2IOAUydJQgoa3WwCr99dpD7bju0ktAtVS1I=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/eza
    cp dist/*.yml $out/share/eza/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rose Pine theme for eza";
    homepage = "https://github.com/rose-pine/eza";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
