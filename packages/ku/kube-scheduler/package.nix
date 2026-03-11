{ lib, kubernetes }:

kubernetes.overrideAttrs (prevAttrs: {
  pname = "kube-scheduler";

  # version is bumped via kubernetes' own updateScript
  passthru = removeAttrs prevAttrs.passthru [ "updateScript" ];

  outputs = [
    "out"
    "man"
  ];

  WHAT = lib.concatStringsSep " " [
    "cmd/kube-scheduler"
  ];

  installPhase = ''
    runHook preInstall
    install -D _output/local/go/bin/kube-scheduler -t $out/bin

    installManPage docs/man/man1/kube-scheduler*

    runHook postInstall
  '';

  meta = kubernetes.meta // {
    description = "Kubernetes Scheduler";
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-scheduler";
    platforms = lib.platforms.linux;
  };
})
