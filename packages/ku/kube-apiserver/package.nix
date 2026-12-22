{
  lib,
  stdenv,
  kubernetes-unwrapped,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kube-apiserver";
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
    install -D ${kubernetes-unwrapped}/bin/kube-apiserver -t $out/bin

    installManPage ${kubernetes-unwrapped.man}/share/man/man1/kube-apiserver*

    runHook postInstall
  '';

  meta = {
    description = "Kubernetes API Server";
    license = lib.licenses.asl20;
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-apiserver";
    platforms = lib.platforms.linux;
  };
}
