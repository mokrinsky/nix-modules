{
  fishPlugins,
  fetchFromGitHub,
  nix-update-script,
}:
fishPlugins.buildFishPlugin {
  pname = "rose-pine";
  version = "0-unstable-2026-10-07";

  src = fetchFromGitHub {
    owner = "rose-pine";
    repo = "fish";
    rev = "b4ccaddaafc91d3c991d542830fdf2fb61128ba0";
    sha256 = "sha256-nTMaJ2sKa/EyvH5iOndS6Q0mdjFOqIiSh/gnLmdb5t8=";
  };

  # Rosé Pine (main): fill in the empty fish_color_valid_path,
  # add fish_color_option and fish_color_status
  patches = [ ./theme-colors.patch ];

  # fish has no vendor directory for themes: it only reads them from
  # $__fish_config_dir/themes, so these have to be linked into
  # ~/.config/fish/themes (e.g. via xdg.configFile in home-manager).
  postInstall = ''
    mkdir -p $out/share/fish/themes
    cp themes/* $out/share/fish/themes/
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rose Pine theme for fish";
    homepage = "https://github.com/rose-pine/fish";
  };
}
