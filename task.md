# Package: vllm

## Stage 1.

For each package dependency <pkg> specified in [mineru.nix](mineru-pkg/mineru.nix) :
1. Look into [mineru](mineru) repository and check its required version (`pyproject.toml`, `setup.py`, `requirements-*.txt`, etc.). If version is not specified, then omit following steps.
2. Check the package version in nixpkgs.
3. If the nixpkgs version doesn't satisfy the requirement, add it into the table in [missing-dependencies.md](mineru-pkg/missing-dependencies.md)

## Stage 2.


Search for a package in nixpkgs using `nix search nixpkgs <pkg-name>`.
Note, that if looking for a Python package with package set, the package set should include both major and minor Python version, e.g. `python313Packages.transformers`, not `python3Packages.transformers`.

If a package is found, but its version is higher than needed, then I recommend to use local copy of nixpkgs repository.

1. Find package file `find /home/kein/repos/nixpkgs -name <pkg-name> -printf '%P\n'`.
   Very often `path/to/<pkg-name>` is a directory with `default.nix` and corresponding patches.
2. Once package `.nix` file is found, look in its git-log to determine the last commit the package had the needed version: `git --git-dir=/home/kein/repos/nixpkgs/.git log -- path/to/package`.
   Mostly version updates have standard commit descriptions in form `<pkg-name>: old_ver -> new_vew`, e.g. `python3Packages.mistral-common: 1.8.5 -> 1.8.8`.
   This is useful, because it's possible to grep for needed version (if the package wasn't bumped several versions straight): `git --git-dir=/home/kein/repos/nixpkgs/.git log -- path/to/package/package.nix  | grep -m 1 -B5 -A10 '<numeric_version>'`.
   This would print the commit at which the package was updated to higher version, and the commit of interest would be right below (adjust `-B5 -A10` if necessary).
3. Knowing the last commit before the package was updated, we can checkout it: `git --git-dir=/home/kein/repos/nixpkgs/.git checkout -q <commit-id>`
4. Ta-Da, `/home/kein/repos/nixpkgs/path/to/package` now contains the needed version of the package.
5. Create a folder here `<pkg-name>-pkg` and copy all the related files of the package into it.
6. Bring the tree state back to HEAD: `git --git-dir=/home/kein/repos/nixpkgs/.git checkout --force -q origin`.
