{
  lib,
  stdenv,
  kubernetes-unwrapped,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kube-scheduler";
  # version is bumped via kubernetes-unwrapped's updateScript
  inherit (kubernetes-unwrapped) version;

  dontUnpack = true;

  nativeBuildInputs = [ installShellFiles ];

  outputs = [
    "out"
    "man"
  ];

  installPhase = ''
    runHook preInstall
    install -D ${kubernetes-unwrapped}/bin/kube-scheduler -t $out/bin

    installManPage ${kubernetes-unwrapped.man}/share/man/man1/kube-scheduler*

    runHook postInstall
  '';

  meta = {
    description = "Kubernetes Scheduler";
    license = lib.licenses.asl20;
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-scheduler";
    platforms = lib.platforms.linux;
  };
}
