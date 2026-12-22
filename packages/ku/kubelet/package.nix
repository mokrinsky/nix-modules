{
  lib,
  stdenv,
  kubernetes-unwrapped,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kubelet";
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
    install -D ${kubernetes-unwrapped}/bin/kubelet -t $out/bin

    installManPage ${kubernetes-unwrapped.man}/share/man/man1/kubelet*

    runHook postInstall
  '';

  meta = {
    description = "Kubernetes Node Agent";
    license = lib.licenses.asl20;
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kubelet";
    platforms = lib.platforms.linux;
  };
}
