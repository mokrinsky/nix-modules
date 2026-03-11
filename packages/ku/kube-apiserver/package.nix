{ lib, kubernetes }:

kubernetes.overrideAttrs (prevAttrs: {
  pname = "kube-apiserver";

  # version is bumped via kubernetes' own updateScript
  passthru = removeAttrs prevAttrs.passthru [ "updateScript" ];

  outputs = [
    "out"
    "man"
  ];

  WHAT = lib.concatStringsSep " " [
    "cmd/kube-apiserver"
  ];

  installPhase = ''
    runHook preInstall
    install -D _output/local/go/bin/kube-apiserver -t $out/bin

    installManPage docs/man/man1/kube-apiserver*

    runHook postInstall
  '';

  meta = kubernetes.meta // {
    description = "Kubernetes API Server";
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-apiserver";
    platforms = lib.platforms.linux;
  };
})
