"""Prepare MinerU's selected repositories using the installed package's registry."""

import json
import sys

from mineru.config import get_config
from mineru.model.download import download_model_repo, verify_model_repo
from mineru.model.registry import get_model_repo, model_repos_for_tier, vlm_model_repo


def repositories(config):
    targets = config["targets"]
    if targets is None:
        if config["api"]:
            tier = "basic" if config["apiTier"] in {"flash", "basic"} else "standard"
            yield from model_repos_for_tier(tier)
        if config["vlm"]:
            engine = config["vlmEngine"]
            if engine == "auto":
                from mineru.kit.commands.vlm_server import _resolve_auto_engine

                engine = _resolve_auto_engine()
            yield vlm_model_repo(engine)
        return

    for target in targets:
        if target["repo"] is not None:
            if any(target[k] is not None for k in ("tier", "small_backend", "vlm_engine")):
                raise ValueError(f"{target['repo']}: choose a repository or a tier/backend selection")
            yield get_model_repo(target["repo"])
        else:
            engine = target["vlm_engine"]
            yield from model_repos_for_tier(
                target["tier"] or "standard",
                small_backend=target["small_backend"],
                vlm_engine="llama-cpp" if engine == "llama_cpp" else engine,
            )


def main(path):
    with open(path) as file:
        config = json.load(file)
    repos = {repo.name: repo for repo in repositories(config)}
    for repo in repos.values():
        result = verify_model_repo(repo)
        if not result.ready:
            if repo.name not in config["packaged"] and get_config().model.source != "local":
                print(f"Downloading {repo.name}", flush=True)
                download_model_repo(repo, reuse_ready=True)
                result = verify_model_repo(repo)
            if not result.ready:
                raise ValueError(f"{repo.name}: missing or invalid: {', '.join(result.missing_paths)}")
        print(f"{repo.name}: verified", flush=True)


if __name__ == "__main__":
    main(sys.argv[1])
