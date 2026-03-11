{ lib, kubernetes }:

kubernetes.overrideAttrs (prevAttrs: {
  pname = "kube-controller-manager";

  # version is bumped via kubernetes' own updateScript
  passthru = removeAttrs prevAttrs.passthru [ "updateScript" ];

  outputs = [
    "out"
    "man"
  ];

  WHAT = lib.concatStringsSep " " [
    "cmd/kube-controller-manager"
  ];

  installPhase = ''
    runHook preInstall
    install -D _output/local/go/bin/kube-controller-manager -t $out/bin

    installManPage docs/man/man1/kube-controller-manager*

    runHook postInstall
  '';

  meta = kubernetes.meta // {
    description = "Kubernetes Controller Manager";
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-controller-manager";
    platforms = lib.platforms.linux;
  };
})
