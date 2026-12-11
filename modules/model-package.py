"""Build a MinerU repository view of a trusted Nix snapshot without copying weights."""

import os
from pathlib import Path
import sys

from mineru.model._download_manifest import is_payload_path, legacy_payload_missing, write_manifest
from mineru.model.download import verify_model_repo
from mineru.model.registry import get_model_repo


def prepare(name, src, out):
    repo = get_model_repo(name)
    root = repo.local_dir()
    root.parent.mkdir(parents=True)
    root.symlink_to(src, target_is_directory=True)
    files = {}
    has_manifest = False
    out.mkdir()
    for directory, children, names in os.walk(src, followlinks=True):
        children[:] = [d for d in children if d not in {".git", ".cache", "._____temp"}]
        for filename in names:
            file = Path(directory, filename)
            relative = file.relative_to(src)
            has_manifest |= filename in {".mineru_complete", ".mineru_files.json"}
            if filename == ".git" or not is_payload_path(relative.as_posix()):
                continue
            if not file.is_file():
                raise ValueError(f"Missing payload file: {relative}")
            with file.open("rb") as stream:
                if stream.read(42).startswith(b"version https://git-lfs.github.com/spec/"):
                    raise ValueError(f"Git LFS pointer in place of payload: {relative}")
            dest = out / relative
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.symlink_to(file)
            files[relative.as_posix()] = file.stat().st_size

    if has_manifest:
        result = verify_model_repo(repo)
        if not result.ready:
            raise ValueError(f"{name}: supplied MinerU metadata failed verification: {result.missing_paths}")
    root.unlink()
    root.symlink_to(out, target_is_directory=True)
    for required in repo.required_paths() or (repo.path(""),):
        missing = legacy_payload_missing(required.local_path())
        if missing:
            raise ValueError(f"{name}: missing model payload: {missing}")

    write_manifest(out / ".mineru_complete", files)
    result = verify_model_repo(repo)
    if not result.ready:
        raise ValueError(f"{name}: packaged repository failed verification: {result.missing_paths}")


if __name__ == "__main__":
    prepare(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
