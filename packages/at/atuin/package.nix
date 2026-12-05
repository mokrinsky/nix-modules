{
  lib,
  bashInteractive,
  fetchFromGitHub,
  gitMinimal,
  installShellFiles,
  ncurses,
  nix-update-script,
  nixosTests,
  openssl,
  ps,
  zstd,
  sqlite,
  pkg-config,
  rustPlatform,
  stdenv,
  writableTmpDirAsHomeHook,
  writeShellScriptBin,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "atuin";
  version = "18.25.1";

  src = fetchFromGitHub {
    owner = "atuinsh";
    repo = "atuin";
    tag = "v${finalAttrs.version}";
    hash = "sha256-fZpe677ju8n3X4Csj7HJDPqcWEFyPE7FL0zVNpiI72g=";
  };

  cargoHash = "sha256-SZKFzRmrz+p2b74SoZgovBoAxPAtL4MjERcv8PTNh5s=";

  # atuin's default features include 'check-updates', which do not make sense
  # for distribution builds. List all other default features.
  # see https://github.com/atuinsh/atuin/blob/main/crates/atuin/Cargo.toml#L42
  buildNoDefaultFeatures = true;
  buildFeatures = [
    "client"
    "clipboard"
    "sync"
  ];

  # The unit tests of `atuin setup` use the AI setup types (McpAction,
  # AgentHistory, ...) without gating them on the feature, so the test binary
  # does not compile without "ai". Only build those test modules with it.
  postPatch = lib.optionalString (!lib.elem "ai" finalAttrs.buildFeatures) ''
    for f in crates/atuin/src/command/client/setup.rs \
             crates/atuin/src/command/client/setup/view.rs; do
      substituteInPlace "$f" \
        --replace-fail '#[cfg(test)]' '#[cfg(all(test, feature = "ai"))]'
    done
  '';

  nativeBuildInputs = [
    installShellFiles
    pkg-config
  ];

  buildInputs = [
    openssl
    zstd
    sqlite
  ];

  # e2e_pty tests drive an interactive bash (needs readline), run `clear`,
  # and create git repositories for workspace filtering; atuin-common's
  # launch path tests check on the shim's children with `ps`
  nativeCheckInputs = [
    bashInteractive
    gitMinimal
    ncurses
    ps
    writableTmpDirAsHomeHook
  ];

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd atuin \
      --bash <($out/bin/atuin gen-completions -s bash) \
      --fish <($out/bin/atuin gen-completions -s fish) \
      --zsh <($out/bin/atuin gen-completions -s zsh)
  '';

  # atuin-daemon's tests race when run in parallel: tests that play a
  # pidfile's holder with the test process's own PID get it sent SIGTERM by
  # another test's daemon takeover, killing the whole test binary. They pass
  # when run one at a time.
  dontUseCargoParallelTests = true;

  checkFlags = [
    # tries to make a network access
    "--skip=registration"
    "--skip=api_client"
    # No such file or directory (os error 2)
    "--skip=sync"
    # PermissionDenied (Operation not permitted)
    "--skip=change_password"
    "--skip=multi_user_test"
    # need a running Postgres
    "--skip=postgres_authenticates_with_the_password_file"
    "--skip=deleting_an_account_needs_its_password"
    "--skip=operator_creates_resets_and_deletes_a_user"
    # timing based, fails when an index reload takes under 100ms
    "--skip=end_history_is_not_starved_by_an_index_reload"
  ]
  # run `atuin pty-proxy`, but unlike the other proxy tests are not gated
  # on the feature
  ++ lib.optionals (!lib.elem "pty-proxy" finalAttrs.buildFeatures) [
    "--skip=the_proxy_follows_its_shell_between_directories"
    "--skip=the_proxy_titles_the_terminal_after_the_program_in_the_foreground"
    "--skip=piped_input_runs_through_the_shell_and_then_ends_it"
    "--skip=a_shell_without_a_terminal_runs_outside_the_proxy"
  ];

  # The e2e tests start an interactive bash, which sources the host's
  # /etc/bashrc when the build is not sandboxed (the darwin default).
  # The nix-darwin config resets PATH, so if the user has atuin installed,
  # the shell integration runs the system atuin instead of the one currently building
  # and no output is captured.
  # The test harness clears the environment before it starts the shell, so
  # NOSYSBASHRC has to be set by the shell it is given. It must be named bash:
  # the pty proxy picks the shell integration from the file name.
  env.ATUIN_E2E_BASH = lib.getExe (
    writeShellScriptBin "bash" ''
      NOSYSBASHRC=1 exec ${lib.getExe bashInteractive} "$@"
    ''
  );

  __darwinAllowLocalNetworking = true;

  passthru = {
    tests = {
      inherit (nixosTests) atuin atuin-programs;
    };
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Replacement for a shell history which records additional commands context with optional encrypted synchronization between machines";
    homepage = "https://github.com/atuinsh/atuin";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "atuin";
  };
})
