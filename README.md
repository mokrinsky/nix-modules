# nix-modules

My personal collection of Nix modules and packages. I prefer keeping reusable staff in a reusable repository, hence this one.

This flake doesn't have any inputs specified, but it's usually pinned to the actual stable branch with small update lag (I update my inputs roughly every month). There's a high chance these versions of the packages are already present in nixpkgs-unstable, but for some reason they were not backported.

Options of every module and the list of packages are on the [docs site](https://mokrinsky.gitlab.io/nix-modules/).

## Why two repositories

The main copy of this repository lives on [GitLab](https://gitlab.com/mokrinsky/nix-modules). However, since GitLab charges $$$ for macOS runners and GitHub has them free, packagers are built through the mirror on GitHub.
