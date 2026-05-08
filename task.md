# Package: mineru-vl-utils

## Stage 1.

For each package dependency <pkg> specified in [mineru-vl-utils.nix](mineru-vl-utils-pkg/mineru-vl-utils.nix):
1. Look into [mineru-vl-utils](mineru-vl-utils) repository and check <pkg> required version (`pyproject.toml`, `setup.py`, `requirements-*.txt`, etc.). If version is not specified, then omit following steps.
2. Check the <pkg> version in nixpkgs, e.g. `nix search nixpkgs <pkg>`.
   Note, that if looking for a Python package with package set, the package set should include both major and minor Python version, e.g. `python313Packages.transformers`, not `python3Packages.transformers`.
3. Check the <pkg> version in local overlay (see [local-packages.md](local-packages.md)).
4. If in nixpkgs there is another major version that satisfies requirements, correct [mineru-vl-utils.nix](mineru-vl-utils-pkg/mineru-vl-utils.nix) expression itself.
   For example, it could require `transformers<5.0.0`, while in nixpkgs there are `transformers-5.5.4` and `transformers_4-4.57.6`.
5. If the nixpkgs version doesn't satisfy the requirement, add <pkg> into the table in [missing-dependencies.md](mineru-vl-utils-pkg/missing-dependencies.md). Even if local satisfies.

`missing-dependencies.md` template:
```
# Missing dependencies: mineru-vl-utils

"Local version": `x.y.z`, `missing`.
"nixpkgs version": `x.y.z`, `missing`.
"Version match" — requirements against any(local, nixpkgs): `yes`, `ignored`, `less`, `higher`, empty.
"required version min": `x.y.z`, empty.
"required version max": `x.y.z`, empty.
"Local conflict" — whether local version conflicts with required version (min/max): `yes`, `no`.

| Name  | Ignore? | Local version | nixpkgs version | required version min | required version max | Version match | Local conflict | Comment |
| ----- | ------- | ------------- | --------------- | -------------------- | -------------------- | ------------- | -------------- | ------- |
| <pkg> |         | x.y.z         | missing         | q.r.s                |  <=t.f.j             | higher        | no             |         |
```

## Stage 2.

For each package <pkg> from [missing-dependencies.md](mineru-vl-utils-pkg/missing-dependencies.md), that satisfies all criteria:
- "Ignore?" is empty
- "nixpkgs version" != `missing`
- "Version match" == `higher`
- "Local conflict" == `no`
copy <pkg> expression from the local clone [nixpkgs](/home/kein/repos/nixpkgs) of nixpkgs repository.

Approximate plan is:
1. Find <pkg> package file `find /home/kein/repos/nixpkgs -name <pkg> -printf '%P\n'`.
   Very often `path/to/<pkg>` is a directory with `default.nix`/`package.nix` and corresponding necessary files.
2. Once <pkg> `.nix` file is found, look at its git-log to determine the last commit <pkg> had the needed version: `git --git-dir=/home/kein/repos/nixpkgs/.git log -- path/to/package`.
   Usually version updates have standard commit descriptions in form `<pkg>: old_ver -> new_vew`, e.g. `python313Packages.mistral-common: 1.8.5 -> 1.8.8`.
   This is useful, because it's possible to grep for needed version (if <pkg> wasn't bumped several versions straight): `git --git-dir=/home/kein/repos/nixpkgs/.git log -- path/to/package/default.nix  | grep -m 1 -B5 -A10 '<numeric_version>'`.
   This would print the commit at which <pkg> was updated to higher version, and the commit of interest would be right below (adjust `-B5 -A10` if necessary).
3. Knowing the last commit before <pkg> was updated, we can checkout it: `git --git-dir=/home/kein/repos/nixpkgs/.git checkout -q <commit-id>`
   Now `/home/kein/repos/nixpkgs/path/to/package` now contains the correct expression for the needed version of <pkg>.
4. Create a folder here `<pkg>-pkg` and copy into it all the related files of <pkg> from local copy of nixpkgs.
5. Add <pkg> to [local-packages.md](local-packages.md).
6. Add <pkg> to overlay in [flake.nix](flake.nix).
7. Bring the tree state back to HEAD: `git --git-dir=/home/kein/repos/nixpkgs/.git checkout --force -q master`.

P.S.: don't care about unstaged changes in [nixpkgs](/home/kein/repos/nixpkgs) if there are.
