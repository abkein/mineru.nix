## Mineru packaging for Nix

The goal is to package [Mineru](./sources/mineru) for Nix.
Nix expressions go into `./pkgs`; sources into `./sources` (if needed).
Nix-wiring goes into [flake](./flake.nix).

[Nixpkgs clone](/home/kein/repos/nixpkgs).

### Priorities

From most to least significant:

1. x86_64-linux
2. CPU-only builds <- bare minimum
3. ROCm toolchain
4. CUDA toolchain <- unable to test
5. Other platforms <- unable to test

So for now, CPU-only build for x86_64-linux would be okay, ROCm support is worth
investigating.
For other platforms, include generic pieces, but here we can't test it.

### Dependency resolution

Go to a next step if previous didn't work:

1. Use packages from nixpkgs by default.
2. Doesn't exist on nixpkgs — create new expression here.
3. If a python package sets an upper/lower limit on a dependency — try relaxing
   that dependency (`pythonRelaxDeps = [ "<pkgs-name>" ];`).
4. If nixpkgs has version older, than needed — try updating the dependency.
   First simply overriding with new src and version. If changes required are more
   substantial — copy expression from nixpkgs here and update.
5. If nixpkgs has version newer, than needed — search for an older compatible
   version in nixpkgs; copy here and modify (if needed).
6. If two packages require incompatible versions of one — pass the older version
   to the package requiring it directly when
   `callPackage <pkg> { dep=older-dep; };`.
  keeping/adding the newer version to the overlay.

### Maintenance

- Put local expressions into `./pkgs/<pkg-name>/default.nix`.
- If a local expression is not needed anymore, delete it.
- For used expressions in ./pkgs, add the packages into the table ./STATUS.md.
- In this repo, you may stage and commit changes freely: tell the git your identity,
  otherwise it will error trying to sign commits without my key.
