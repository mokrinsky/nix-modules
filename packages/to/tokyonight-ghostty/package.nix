{
  stdenvNoCC,
  fetchFromGitLab,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tokyonight-ghostty";
  version = "1.1.2";

  src = fetchFromGitLab {
    owner = "mokrinsky";
    repo = "tokyonight-extra";
    tag = finalAttrs.version;
    hash = "sha256-xTDfCvyKT+IH0iDS3HGAiEsKbibEdfn7z83Ppb5cMeA=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/ghostty/themes
    cp ghostty/tokyonight_* $out/share/ghostty/themes/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Tokyo Night theme for Ghostty";
    homepage = "https://gitlab.com/mokrinsky/tokyonight-extra";
    license = lib.licenses.asl20;
    platforms = lib.platforms.all;
  };
})
