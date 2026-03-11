{
  fishPlugins,
  fetchFromGitHub,
  lib,
  saml2aws,
  nix-update-script,
}:
fishPlugins.buildFishPlugin {
  pname = "saml2aws-fish-completions";
  version = "1.0.0-unstable-2022-12-22";

  src = fetchFromGitHub {
    owner = "ManoManoTech";
    repo = "saml2aws-fish-completions";
    rev = "44a7bde7f0603e5f0ff1e33be72baf7fa9888a5d";
    hash = "sha256-PBIxT7zI2DHtu63RYPEprcOK/hpqOCA09oOV7f0H16E=";
  };

  checkPlugins = [ fishPlugins.fishtape_3 ];
  # fishtape runs every test file in a new fish, and tests run before install,
  # so set things up in the (temporary) user config:
  # - fish autoloads completions only for commands found in PATH
  # - on darwin the host /etc/fish/config.fish may reset PATH, and the user
  #   config.fish is read after it
  checkPhase = ''
    mkdir -p $HOME/.config/fish/completions
    cp completions/*.fish $HOME/.config/fish/completions/
    echo "set -p PATH ${saml2aws}/bin" > $HOME/.config/fish/config.fish
    fishtape tests/*.test.fish
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Fish completions for saml2aws";
    homepage = "https://github.com/ManoManoTech/saml2aws-fish-completions";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
