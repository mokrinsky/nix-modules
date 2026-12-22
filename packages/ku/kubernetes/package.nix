{
  lib,
  stdenv,
  kubernetes-unwrapped,
  makeWrapper,
  installShellFiles,
  kubectl,
  nixosTests,
}:

stdenv.mkDerivation {
  pname = "kubernetes";
  # version is bumped via kubernetes-unwrapped's updateScript
  inherit (kubernetes-unwrapped) version;

  dontUnpack = true;

  nativeBuildInputs = [
    makeWrapper
    installShellFiles
  ];

  outputs = [
    "out"
    "man"
    "pause"
  ];

  installPhase = ''
    runHook preInstall
    for p in kubeadm kubelet kube-apiserver kube-controller-manager kube-proxy kube-scheduler; do
      install -D ${kubernetes-unwrapped}/bin/$p -t $out/bin
    done

    install -D ${kubernetes-unwrapped.pause}/bin/pause -t $pause/bin

    # kubectl has its own man pages
    mkdir -p $man/share/man/man1
    find ${kubernetes-unwrapped.man}/share/man/man1 -type f ! -name 'kubectl*' \
      -exec install -m 444 -t $man/share/man/man1 {} +

    ln -s ${kubectl}/bin/kubectl $out/bin/kubectl

    # Unfortunately, kube-addons-main.sh only looks for the lib file in either the
    # current working dir or in /opt. We have to patch this for now.
    substitute ${kubernetes-unwrapped}/share/addon-manager/kube-addons-main.sh $out/bin/kube-addons \
      --subst-var out

    chmod +x $out/bin/kube-addons
    wrapProgram $out/bin/kube-addons --set "KUBECTL_BIN" "$out/bin/kubectl"

    cp ${kubernetes-unwrapped}/share/addon-manager/kube-addons.sh $out/bin/kube-addons-lib.sh

    installShellCompletion --cmd kubeadm \
      --bash <($out/bin/kubeadm completion bash) \
      --zsh <($out/bin/kubeadm completion zsh)
    runHook postInstall
  '';

  passthru.tests = nixosTests.kubernetes // {
    inherit kubectl;
  };

  meta = {
    description = "Production-Grade Container Scheduling and Management";
    license = lib.licenses.asl20;
    homepage = "https://kubernetes.io";
    platforms = lib.platforms.linux;
  };
}
