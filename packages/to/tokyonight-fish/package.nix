{
  stdenvNoCC,
  fetchFromGitLab,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tokyonight-fish";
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

    # themes for `fish_config theme`; fish only reads them from
    # $__fish_config_dir/themes, so they have to be linked there
    mkdir -p $out/share/fish/themes
    cp fish_themes/*.theme $out/share/fish/themes/

    # color scripts to `source` from config.fish
    mkdir -p $out/share/fish/tokyonight
    cp fish/*.fish $out/share/fish/tokyonight/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Tokyo Night theme for fish";
    homepage = "https://gitlab.com/mokrinsky/tokyonight-extra";
    license = lib.licenses.asl20;
    platforms = lib.platforms.all;
  };
})
