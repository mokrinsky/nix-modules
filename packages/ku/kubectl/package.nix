{
  lib,
  stdenv,
  kubernetes-unwrapped,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kubectl";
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
    install -D ${kubernetes-unwrapped}/bin/kubectl -t $out/bin

    installManPage ${kubernetes-unwrapped.man}/share/man/man1/kubectl*

    installShellCompletion --cmd kubectl \
      --bash <($out/bin/kubectl completion bash) \
      --fish <($out/bin/kubectl completion fish) \
      --zsh <($out/bin/kubectl completion zsh)
    runHook postInstall
  '';

  meta = {
    description = "Kubernetes CLI";
    license = lib.licenses.asl20;
    homepage = "https://github.com/kubernetes/kubernetes";
    mainProgram = "kubectl";
    platforms = lib.platforms.unix;
  };
}
