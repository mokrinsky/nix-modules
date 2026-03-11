{
  stdenvNoCC,
  fetchFromGitHub,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation {
  pname = "rose-pine-tm-theme";
  version = "0-unstable-2026-06-22";

  src = fetchFromGitHub {
    owner = "rose-pine";
    repo = "tm-theme";
    rev = "6d556734541ccb04172e81fd58de4a35fff72d19";
    hash = "sha256-5+fG21KbB7bdPvszkz9Ftl6fCDGs17fJNTAXFRFWZGo=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/tmTheme
    cp dist/*.tmTheme $out/share/tmTheme/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rose Pine theme for TextMate-compatible tools (bat, sublime, etc.)";
    homepage = "https://github.com/rose-pine/tm-theme";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
