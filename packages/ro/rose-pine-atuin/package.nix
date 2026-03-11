{
  stdenvNoCC,
  fetchFromGitHub,
  lib,
  nix-update-script,
}:
stdenvNoCC.mkDerivation {
  pname = "rose-pine-atuin";
  version = "0-unstable-2026-08-24";

  src = fetchFromGitHub {
    owner = "rose-pine";
    repo = "atuin";
    rev = "4680e8a3eda07476bfb73ee040df005d604e65ed";
    hash = "sha256-iEH0Jp7mKaIsfdpvG3FzRSYwx76RoV/iEAk1m1JMR5k=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/atuin/themes
    cp dist/*.toml $out/share/atuin/themes/

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rose Pine theme for atuin";
    homepage = "https://github.com/rose-pine/atuin";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
