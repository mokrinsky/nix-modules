{
  lib,
  stdenv,
  kubernetes-unwrapped,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kube-controller-manager";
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
    install -D ${kubernetes-unwrapped}/bin/kube-controller-manager -t $out/bin

    installManPage ${kubernetes-unwrapped.man}/share/man/man1/kube-controller-manager*

    runHook postInstall
  '';

  meta = {
    description = "Kubernetes Controller Manager";
    license = lib.licenses.asl20;
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kube-controller-manager";
    platforms = lib.platforms.linux;
  };
}
