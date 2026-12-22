# Compiles everything once. kubernetes, kubectl and the kube-* packages only copy
# their files out of it: copy, not symlink, so that they don't pull all of it into
# their runtime closure.
{
  lib,
  stdenv,
  buildGoModule,
  fetchFromGitHub,
  which,
  rsync,
  installShellFiles,
  runtimeShell,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "kubernetes-unwrapped";
  version = "1.38.0";

  src = fetchFromGitHub {
    owner = "kubernetes";
    repo = "kubernetes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-6ozOr5Ml3HMrfA3YD0Qhfaxw9RvDxdB0eE2Aad3eoUo=";
  };

  vendorHash = null;

  doCheck = false;

  nativeBuildInputs = [
    which
    rsync
    installShellFiles
  ];

  outputs = [
    "out"
    "man"
  ]
  ++ lib.optional stdenv.hostPlatform.isLinux "pause";

  # not in `patches`: nix-update checks those by building the package with only $out,
  # which fails for a multi-output package and aborts the update
  postPatch = ''
    patch -p1 < ${./fixup-addonmanager-lib-path.patch}
  '';

  # everything but kubectl is packaged for Linux only
  WHAT = lib.concatStringsSep " " (
    [ "cmd/kubectl" ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      "cmd/kubeadm"
      "cmd/kubelet"
      "cmd/kube-apiserver"
      "cmd/kube-controller-manager"
      "cmd/kube-proxy"
      "cmd/kube-scheduler"
    ]
  );

  buildPhase = ''
    runHook preBuild
    substituteInPlace "hack/update-generated-docs.sh" --replace-warn "make" "make SHELL=${runtimeShell}"
    patchShebangs ./hack ./cluster/addons/addon-manager
    make "SHELL=${runtimeShell}" "WHAT=$WHAT"
    ./hack/update-generated-docs.sh
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    for p in $WHAT; do
      install -D _output/local/go/bin/''${p##*/} -t $out/bin
    done

    installManPage docs/man/man1/*.[1-9]

    install -D cluster/addons/addon-manager/kube-addons{,-main}.sh -t $out/share/addon-manager
  ''
  + lib.optionalString stdenv.hostPlatform.isLinux ''
    cc build/pause/linux/pause.c -o pause
    install -D pause -t $pause/bin
  ''
  + ''
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Kubernetes binaries and man pages, shared by the kubernetes packages";
    license = lib.licenses.asl20;
    homepage = "https://kubernetes.io";
    platforms = lib.platforms.unix;
  };
})
