# colima for macOS without qemu, based on the package from nixpkgs.
# Without qemu-img in PATH colima defaults to vz and keeps the qcow2 image as
# is, lima converts it by itself. `--vm-type qemu` and `--arch` different from
# the host's need qemu, so they don't work here: use `--vz-rosetta` for amd64.
{
  lib,
  stdenv,
  darwin,
  buildGoModule,
  docker,
  fetchFromGitHub,
  installShellFiles,
  lima,
  makeWrapper,
  nix-update-script,
  procps,
  testers,
}:

buildGoModule (finalAttrs: {
  pname = "colima";
  version = "0.10.3";

  src = fetchFromGitHub {
    owner = "abiosoft";
    repo = "colima";
    tag = "v${finalAttrs.version}";
    hash = "sha256-FBFL3VO6t7SaGnZBT2qBD1DbRg14klBpiPiaELbRfIY=";
    # We need the git revision
    leaveDotGit = true;
    postFetch = ''
      git -C $out rev-parse --short HEAD > $out/.git-revision
      rm -rf $out/.git
    '';
  };

  nativeBuildInputs = [
    installShellFiles
    makeWrapper
    darwin.DarwinTools
  ];

  vendorHash = "sha256-j1RuG3CTGfVNfT/v+C2pZgb58c9cxa2op3LA/F5rNWo=";

  # disable flaky Test_extractZones
  # https://hydra.nixos.org/build/212378003/log
  excludedPackages = "gvproxy";

  env.CGO_ENABLED = 1;

  preConfigure = ''
    ldflags="-s -w -X github.com/abiosoft/colima/config.appVersion=${finalAttrs.version} \
    -X github.com/abiosoft/colima/config.revision=$(cat .git-revision)"
  '';

  postInstall = ''
    # colima checks for Rosetta with `pgrep oahd`, without pgrep in PATH (like in
    # the home-manager service) `--vz-rosetta` is silently ignored. The system
    # one is used on darwin, procps from nixpkgs has no pgrep there.
    wrapProgram $out/bin/colima \
      --suffix PATH : ${if stdenv.hostPlatform.isDarwin then "/usr/bin" else lib.makeBinPath [ procps ]} \
      --prefix PATH : ${
        lib.makeBinPath [
          lima
          docker
        ]
      }

    installShellCompletion --cmd colima \
      --bash <($out/bin/colima completion bash) \
      --fish <($out/bin/colima completion fish) \
      --zsh <($out/bin/colima completion zsh)
  '';

  passthru = {
    tests.version = testers.testVersion {
      package = finalAttrs.finalPackage;
      command = "HOME=$(mktemp -d) colima version";
    };
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Container runtimes with minimal setup (vz only, without qemu)";
    homepage = "https://github.com/abiosoft/colima";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "colima";
  };
})
