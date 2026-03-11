{
  stdenvNoCC,
  fetchFromGitLab,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tokyonight-delta";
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

    mkdir -p $out/share/delta
    cp delta/*.gitconfig $out/share/delta/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Tokyo Night theme for delta";
    homepage = "https://gitlab.com/mokrinsky/tokyonight-extra";
    license = lib.licenses.asl20;
    platforms = lib.platforms.all;
  };
})
