{
  tmuxPlugins,
  fetchFromGitHub,
  lib,
  check-jsonschema,
  python3,
  nix-update-script,
}:
tmuxPlugins.mkTmuxPlugin {
  pluginName = "tmux-which-key";
  rtpFilePath = "plugin.sh.tmux";
  version = "0-unstable-2026-05-16";

  src = fetchFromGitHub {
    owner = "alexwforsythe";
    repo = "tmux-which-key";
    rev = "85fb9756447b989f3b94e515d1e6ee7fec76cba2";
    hash = "sha256-eEFe85W/byPtxiRhdAaT22fEFNKsi5AEKsYAuDYcTCo=";
  };

  buildInputs = [
    check-jsonschema
    (python3.withPackages (ps: with ps; [ pyyaml ]))
  ];

  patches = [
    ./default.patch
  ];

  postPatch = ''
    substituteInPlace plugin.sh.tmux --replace-fail \
      python3 "${lib.getExe (python3.withPackages (ps: with ps; [ pyyaml ]))}"
  '';

  preInstall = ''
    rm -rf plugin/pyyaml
    ln -s ${python3.pkgs.pyyaml.src} plugin/pyyaml
  '';

  postInstall = ''
    patchShebangs plugin.sh.tmux plugin/build.py
  '';

  meta = {
    homepage = "https://github.com/alexwforsythe/tmux-which-key";
    description = "Tmux plugin that allows users to select actions from a customizable popup menu";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
}
# mkTmuxPlugin replaces passthru.updateScript with a bare nix-update-script,
# which cannot tell the version of a package pinned to a commit
// {
  updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };
}
