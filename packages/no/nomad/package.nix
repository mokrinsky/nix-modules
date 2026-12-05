# Based on nixpkgs pkgs/applications/networking/cluster/nomad, flattened to a
# single (latest) version. Nomad pins the Go version per release series, see
# https://github.com/hashicorp/nomad/blob/main/.go-version
{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nixosTests,
  installShellFiles,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "nomad";
  version = "2.1.1";

  src = fetchFromGitHub {
    owner = "hashicorp";
    repo = "nomad";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Cv6fe8AKNuTNAJYmNI6mgxP9NvVzGizZIYbUVVm8Olw=";
  };

  vendorHash = "sha256-d8PfBcwz/7Pi6nRhnKNpRkCDxqXMzw9graSa4AkB76A=";

  subPackages = [ "." ];

  nativeBuildInputs = [ installShellFiles ];

  ldflags = [
    "-X github.com/hashicorp/nomad/version.Version=${finalAttrs.version}"
    "-X github.com/hashicorp/nomad/version.VersionPrerelease="
    "-X github.com/hashicorp/nomad/version.BuildDate=1970-01-01T00:00:00Z"
  ];

  # ui:
  #  Nomad release commits include the compiled version of the UI, but the file
  #  is only included if we build with the ui tag.
  tags = [ "ui" ];

  preCheck = ''
    export PATH="$PATH:$NIX_BUILD_TOP/go/bin"
  '';

  postInstall = ''
    echo "complete -C $out/bin/nomad nomad" > nomad.bash
    installShellCompletion nomad.bash
  '';

  __structuredAttrs = true;

  passthru = {
    tests.nomad = nixosTests.nomad;
    updateScript = nix-update-script { };
  };

  meta = {
    homepage = "https://developer.hashicorp.com/nomad";
    description = "Distributed, Highly Available, Datacenter-Aware Scheduler";
    changelog = "https://github.com/hashicorp/nomad/blob/v${finalAttrs.version}/CHANGELOG.md";
    mainProgram = "nomad";
    license = lib.licenses.bsl11;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [
      rushmorem
      techknowlogick
      cottand
    ];
  };
})
