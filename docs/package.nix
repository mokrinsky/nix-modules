{
  lib,
  pkgs,
  nixosOptionsDoc,
  mdbook,
  python3,
  runCommand,
  writeText,
  nix-modules,
  home-manager,
}:
let
  repoUrl = "https://gitlab.com/mokrinsky/nix-modules";
  urlPrefix = "${repoUrl}/-/blob/master/";

  # store paths of declarations -> links to the repository.
  # Don't compare with "${nix-modules}": for the relative `path:../.` input
  # some Nix versions give it an outPath that differs from where the module
  # files end up (e.g. the parent's source with `/docs/..`), so strip any
  # store prefix and keep paths that point into modules/.
  toDeclaration =
    decl:
    let
      match = builtins.match "${builtins.storeDir}/[^/]+/(modules/.*)" (toString decl);
      rel = lib.head match;
    in
    if match != null then
      {
        name = rel;
        url = urlPrefix + rel;
      }
    else
      decl;

  # modules/*/default.nix are `{ modulesSelf, class }: module` factories,
  # so use the flake outputs where they are already applied
  mkOptionsDoc =
    {
      module,
      modules ? [ ],
      specialArgs ? { },
    }:
    let
      eval = lib.evalModules {
        modules = [
          module
          {
            # config of the modules sets options of the host system
            # (nix.settings, home.packages, ...), which aren't declared here
            _module.check = false;
            _module.args = { inherit pkgs; };
          }
        ]
        ++ modules;
        inherit specialArgs;
      };
    in
    nixosOptionsDoc {
      options = removeAttrs eval.options [ "_module" ];
      transformOptions = opt: opt // { declarations = map toDeclaration opt.declarations; };
      warningsAreErrors = false;
    };

  scopes = [
    {
      file = "nixos.md";
      title = "NixOS modules";
      usage = "nix-modules.nixosModules.default";
      doc = mkOptionsDoc { module = nix-modules.nixosModules.default; };
    }
    {
      file = "darwin.md";
      title = "nix-darwin modules";
      usage = "nix-modules.darwinModules.default";
      doc = mkOptionsDoc { module = nix-modules.darwinModules.default; };
    }
    {
      file = "home-manager.md";
      title = "home-manager modules";
      usage = "nix-modules.homeManagerModules.default";
      doc = mkOptionsDoc {
        module = nix-modules.homeManagerModules.default;
        # home-manager modules use lib.hm in option declarations
        specialArgs.lib = import "${home-manager}/modules/lib/stdlib-extended.nix" lib;
      };
    }
    {
      file = "flake-parts.md";
      title = "flake-parts modules";
      usage = "nix-modules.flakeModules.default";
      doc = mkOptionsDoc {
        module = nix-modules.flakeModules.default;
        # module args normally provided by flake-parts, only used in config
        modules = [
          {
            _module.args = {
              inputs = { };
              withSystem = _: _: { };
            };
          }
        ];
      };
    }
  ];

  # legacyPackages, not packages: the latter hides packages unavailable
  # on the build platform (e.g. linux-only ones when built on darwin).
  # Keep only derivations to drop the makeScope helpers.
  packages = lib.filterAttrs (
    _: lib.isDerivation
  ) nix-modules.legacyPackages.${pkgs.stdenv.hostPlatform.system};

  escapeCell = s: lib.replaceStrings [ "|" "\n" ] [ "\\|" " " ] s;

  packagesMd =
    let
      row =
        name: pkg:
        let
          meta = pkg.meta or { };
          homepage = if meta ? homepage then "[${name}](${meta.homepage})" else name;
          # only the kernels this repo cares about, full lists are huge
          platforms = lib.concatStringsSep ", " (
            lib.filter (
              kernel:
              lib.any (p: lib.isString p && lib.hasSuffix "-${kernel}" p) (meta.platforms or [ ])
            ) [ "linux" "darwin" ]
          );
          # same store prefix issue as in toDeclaration
          match =
            if meta ? position then
              builtins.match "${builtins.storeDir}/[^/]+/(packages/[^:]*)(:.*)?" meta.position
            else
              null;
          source = if match != null then "[source](${urlPrefix}${lib.head match})" else "";
        in
        "| ${homepage} | `${pkg.version or ""}` | ${escapeCell (meta.description or "")} | ${platforms} | ${source} |";
    in
    writeText "packages.md" ''
      # Packages

      Available as `nix-modules.packages.<system>.<name>`, `nix-modules.legacyPackages.<system>.<name>`
      or through `nix-modules.overlays.default`.

      | Name | Version | Description | Platforms | |
      |------|---------|-------------|-----------|-|
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList row packages)}
    '';

  introduction = writeText "introduction.md" ''
    # nix-modules

    Modules and packages from [${lib.removePrefix "https://" repoUrl}](${repoUrl}).

    ```nix
    {
      inputs.nix-modules.url = "gitlab:mokrinsky/nix-modules";
    }
    ```

    ${lib.concatMapStrings (s: ''
      - [${s.title}](${s.file}): `${s.usage}`
    '') scopes}- [Packages](packages.md)
  '';

  summary = writeText "SUMMARY.md" ''
    # Summary

    [Introduction](introduction.md)

    ${lib.concatMapStrings (s: ''
      - [${s.title}](${s.file})
    '') scopes}- [Packages](packages.md)
  '';

  bookToml = writeText "book.toml" ''
    [book]
    title = "nix-modules"
    language = "en"
    src = "src"

    [output.html]
    git-repository-url = "${repoUrl}"
    git-repository-icon = "fab-gitlab"
    # Rosé Pine Dawn / Rosé Pine, see theme/rose-pine.css
    default-theme = "light"
    preferred-dark-theme = "coal"
    additional-css = ["theme/rose-pine.css"]

    [output.html.search]
    limit-results = 50
  '';
in
runCommand "nix-modules-docs"
  {
    nativeBuildInputs = [
      mdbook
      python3
    ];
  }
  ''
    mkdir -p book/src
    cp ${bookToml} book/book.toml
    cp -r ${./theme} book/theme
    cp ${summary} book/src/SUMMARY.md
    cp ${introduction} book/src/introduction.md
    cp ${packagesMd} book/src/packages.md
    ${lib.concatMapStrings (s: ''
      {
        echo '# ${s.title}'
        echo
        echo 'Import `${s.usage}`.'
        echo
        python3 ${./fix-option-links.py} < ${s.doc.optionsCommonMark}
      } > book/src/${s.file}
    '') scopes}
    mdbook build book --dest-dir "$out"
  ''
