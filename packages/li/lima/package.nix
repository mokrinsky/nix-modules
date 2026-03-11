# lima for macOS without qemu, VMs run on Virtualization.framework (vz).
# Based on lima + lima-full from nixpkgs: limactl is not wrapped with qemu and
# the guest agents for other architectures are always included.
# Without qemu-img lima falls back to its native disk image code.
{
  lib,
  buildGoModule,
  fetchFromGitHub,
  installShellFiles,
  darwin,
  nix-update-script,
  apple-sdk_15,
  writableTmpDirAsHomeHook,
  versionCheckHook,
}:

buildGoModule (finalAttrs: {
  pname = "lima";
  version = "2.3.0";

  src = fetchFromGitHub {
    owner = "lima-vm";
    repo = "lima";
    tag = "v${finalAttrs.version}";
    hash = "sha256-SZweWHyzBL1A0ouvNzGFyYYp465f1/4GT6lBNmIH9MM=";
  };

  vendorHash = "sha256-eDw0ouubM0EqKXq6977fx61kTT9P4zSmRBnmkpMQAXI=";

  nativeBuildInputs = [
    installShellFiles
    darwin.sigtool

    # For checkPhase, and installPhase(required to build completion)
    writableTmpDirAsHomeHook
  ];

  buildInputs = [ apple-sdk_15 ];

  postPatch = ''
    substituteInPlace Makefile \
      --replace-fail 'codesign -f -v --entitlements vz.entitlements -s -' 'codesign -f --entitlements vz.entitlements -s -' \
      --replace-fail 'rm -rf _output vendor' 'rm -rf _output'
  '';

  # It attaches entitlements with codesign and strip removes those,
  # voiding the entitlements and making it non-operational.
  dontStrip = true;

  buildPhase =
    let
      makeFlags = [
        "VERSION=v${finalAttrs.version}"
        "CC=cc"
        "GUESTAGENTS=$(call guestagent_path,LINUX,$(NATIVE_GUESTAGENT_ARCH))"
      ];
    in
    ''
      runHook preBuild

      make ${lib.escapeShellArgs makeFlags} clean limactl helpers guestagents templates

      runHook postBuild
    '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r _output/* $out

    installShellCompletion --cmd limactl \
      --bash <($out/bin/limactl completion bash) \
      --fish <($out/bin/limactl completion fish) \
      --zsh <($out/bin/limactl completion zsh)

    runHook postInstall
  '';

  nativeInstallCheckInputs = [
    # Workaround for: "panic: $HOME is not defined" at https://github.com/lima-vm/lima/blob/cb99e9f8d01ebb82d000c7912fcadcd87ec13ad5/pkg/limayaml/defaults.go#L53
    writableTmpDirAsHomeHook
    versionCheckHook
  ];
  doInstallCheck = true;
  versionCheckProgram = "${placeholder "out"}/bin/limactl";
  versionCheckKeepEnvironment = [ "HOME" ];

  installCheckPhase = ''
    runHook preInstallCheck

    USER=nix $out/bin/limactl validate templates/default.yaml

    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Linux virtual machines with automatic file sharing and port forwarding (vz only, without qemu)";
    homepage = "https://github.com/lima-vm/lima";
    changelog = "https://github.com/lima-vm/lima/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    platforms = lib.platforms.darwin;
    mainProgram = "limactl";
  };
})
