{ lib, kubernetes }:

kubernetes.overrideAttrs (prevAttrs: {
  pname = "kubectl";

  # version is bumped via kubernetes' own updateScript
  passthru = removeAttrs prevAttrs.passthru [ "updateScript" ];

  outputs = [
    "out"
    "man"
  ];

  WHAT = lib.concatStringsSep " " [
    "cmd/kubectl"
  ];

  installPhase = ''
    runHook preInstall
    install -D _output/local/go/bin/kubectl -t $out/bin

    installManPage docs/man/man1/kubectl*

    installShellCompletion --cmd kubectl \
      --bash <($out/bin/kubectl completion bash) \
      --fish <($out/bin/kubectl completion fish) \
      --zsh <($out/bin/kubectl completion zsh)
    runHook postInstall
  '';

  meta = kubernetes.meta // {
    description = "Kubernetes CLI";
    homepage = "https://github.com/kubernetes/kubectl";
    mainProgram = "kubectl";
    platforms = lib.platforms.unix;
  };
})
