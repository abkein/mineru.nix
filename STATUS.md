# MinerU 4.4.3

Build the base package with `nix build`. The output contains both the `mineru` CLI and `mineru-kit` for direct local parsing. For example, `./result/bin/mineru-kit parse input.pdf --tier flash -o output.md` writes Markdown. Model-backed PDF parsing needs weights at runtime. Use `./result/bin/mineru-kit models download --tier standard` to prepare them.

On Linux the base package uses ONNX Runtime for the small models and llama.cpp for the vision-language model. Set `MINERU_MODEL_ONNX_DEVICE=cpu` to select CPU inference. With default device settings the Linux build can also use Vulkan through the ONNX WebGPU plugin and llama.cpp. Upstream's x86_64 llama.cpp wheel requires an x86-64-v3 CPU, including AVX2. [Upstream device selection](https://github.com/opendatalab/MinerU/blob/mineru-4.4.3-released/docs/en/usage/tiers.md) · [llama.cpp wheel requirements](https://github.com/opendatalab/mineru-llama-cpp/tree/v0.2.1#readme)

The `mineru-rocm` output adds the upstream Torch extra on x86_64-linux. The tested nixpkgs revision `925cc372e9997e6292201ba4905e79d8891ff5a2` provides cached AOTriton 0.12b and ROCm PyTorch. With MinerU 4.3.0 on jeta, Torch 2.15.0 reported ROCm 7.2 and selected the Radeon 780M as `cuda:0`. The user’s Standard-tier run with Torch and llama.cpp parsed all 15 pages of `test.en.pdf`, including 356 successful inline VLM recognitions.

The x86_64-linux `mineru-full` and `mineru-rocm-full` outputs add vLLM 0.29.0 to the CPU and ROCm Torch environments respectively. With MinerU 4.3.0, the ROCm full output built on jeta with vLLM targeting `gfx1103` and passed all six MinerU package tests. MinerU selected Torch and vLLM automatically. The installed vLLM CLI passed `vllm serve --help`, and its fused SiLU kernel matched the PyTorch result on the Radeon 780M. Pixtral uses vLLM's built-in multimodal encoder attention as of [vLLM PR #52185](https://github.com/vllm-project/vllm/pull/52185).

The flake currently targets `gfx1150` for ROCm vLLM. The multi-architecture build on jeta was cancelled during compilation of the `gfx950` attention kernel. To build this variant on another x86_64-linux host, run `nix build -L .#mineru-rocm-full`.

### Standard-tier parsing with MinerU 4.3.0 and vLLM on jeta

The embedded vLLM engine loaded the local Qwen2-VL weights, then exhausted the 780M's 15 GiB GPU memory budget while profiling a maximum-size video at startup. The following local server settings parsed page 3 of `test.en.pdf` at Standard tier. vLLM served 43 chat completions, including all 27 inline recognitions.

Start the server from the repository root with the local models in `runs/mineru-conf`.

```sh
MINERU_HOME="$PWD/runs/mineru-conf" MINERU_MODEL_SOURCE=local \
  ./runs/result-mineru-rocm-full/bin/mineru-openai-server --engine vllm -- \
    --host 127.0.0.1 --port 30000 --served-model-name mineru \
    --limit-mm-per-prompt '{"image":1,"video":0}' --skip-mm-profiling \
    --max-model-len 8192 --max-num-seqs 2 --enforce-eager
```

In another terminal, direct the parser to that server.

```sh
MINERU_HOME="$PWD/runs/mineru-conf" MINERU_MODEL_SOURCE=local \
  MINERU_MODEL_SMALL_BACKEND=torch MINERU_MODEL_VLM_SERVER_URL=http://127.0.0.1:30000 \
  MINERU_MODEL_VLM_MODEL=mineru ./runs/result-mineru-rocm-full/bin/mineru-kit \
    parse --tier standard --pages 3 runs/tests/test.en.pdf -o runs/tests/page3-vllm.md
```

## NixOS and Home Manager modules

Add `inputs.mineru.url = "github:abkein/mineru.nix";` to the consuming flake. A Home Manager configuration can import the CLI module and select CPU inference.

```nix
{
  imports = [ inputs.mineru.homeModules.default ];
  programs.mineru = {
    enable = true;
    settings.model.onnx_device = "cpu";
  };
}
```

`programs.mineru` is also available through `inputs.mineru.nixosModules.default`. The module installs the public CLI commands, including `mineru`, `mineru-kit`, and `mineru-models-download`. Each wrapper sets defaults for that command and its workers. For example, `MINERU_MODEL_BASE_DIR=/mnt/models mineru-kit models show` overrides the model path for one invocation.

| Option | Home Manager CLI | NixOS CLI | NixOS services |
| --- | --- | --- | --- |
| `homeDir` (`MINERU_HOME`) | `$XDG_CONFIG_HOME/mineru` | `~/.mineru` | `/var/lib/mineru` |
| `modelsDir` (`MINERU_MODEL_BASE_DIR`) | `$XDG_CACHE_HOME/mineru` | `$MINERU_HOME/models` | `/var/cache/mineru` |

MinerU writes its own `config.yaml` and manages model downloads. To reuse an existing model cache, set `modelsDir` to its absolute path and grant the service user `mineru` access to the directory and its contents. Set `settings.model.source = "local"` for offline use with prepared weights.

### NixOS services

The WebUI connects to a separate parsing API. For tiers that need a VLM, the API connects to a separate OpenAI-compatible server. Enable all three locally with the following configuration.

```nix
{
  imports = [ inputs.mineru.nixosModules.default ];
  services.mineru = {
    api = {
      enable = true;
      tier = "standard";
      port = 8001;
      concurrency = 2;
      settings.model.onnx_device = "cpu";
    };
    webui = {
      enable = true;
      maxPages = 50;
      extraEnvironment.GRADIO_ANALYTICS_ENABLED = "False";
    };
    vlm.enable = true;
  };
}
```

| Unit | Default listener | Backend option | Default backend |
| --- | --- | --- | --- |
| `mineru-webui` | `127.0.0.1:7860` | `webui.apiUrl` | `http://127.0.0.1:8000` |
| `mineru-api` | `127.0.0.1:8000` | `api.vlmServerUrl` | `http://127.0.0.1:30000` |
| `mineru-vlm` | `127.0.0.1:30000` | `vlm.engine` | `auto` |

The URLs follow the backend's `host` and `port`, so the WebUI above uses port 8001. Wildcard binds (`0.0.0.0` and `::`) resolve to loopback for local clients. When the matching local unit is enabled, systemd starts it first. Each service can also run independently. Disabling a backend unit leaves its default URL in place for a separately managed server. To use a remote VLM, set `api.vlmServerUrl = "https://vlm.example.org/v1";` and leave `vlm.enable` off. Flash and Basic parsing do not require a VLM.

Each listener accepts `host`, `port`, `openFirewall`, `extraArgs` and `extraEnvironment`. Replace per-service `environmentFile` with a string attribute set such as `api.extraEnvironment.OMP_NUM_THREADS = "4";`. For a runtime file, use `systemd.services.mineru-api.serviceConfig.EnvironmentFile`. Keep secrets out of `settings`, `extraArgs` and `extraEnvironment`, which are public in the Nix store.

| Service | Additional command options |
| --- | --- |
| `api` | `uploadDir`, `tier`, `retentionSeconds`, `concurrency`, `taskTimeout`, `urlTimeout`, `allowHttpSource`, `disableImageAnalysis`, `preloadModels`, `logLevel` |
| `api` VLM client | `vlmServerUrl`, `vlmModel`, `vlmHttpTimeout`, `vlmMaxConcurrency` |
| `webui` | `apiUrl`, `outputDir`, `maxPages`, `concurrency`, `enableExample`, `enableApi` |
| `vlm` | `engine` selects `auto`, `llama-cpp`, `vllm` or `lmdeploy`. Use `extraArgs` for native engine flags. |

`api.tier` defaults to `null`, which omits `--tier`. Explicit values are `auto`, `flash`, `basic`, `standard` and `advanced`. Set `services.mineru.package = inputs.mineru.packages.x86_64-linux.mineru-rocm-full;` and `services.mineru.vlm.engine = "vllm";` for the packaged ROCm vLLM engine.

### Service settings and credentials

Use the field names from `config.yaml` under the appropriate service's `settings`. Unset fields preserve MinerU's file values and defaults.

- All three services accept `log.level`, `update_check.enabled` and `update_check.source`. The API's `logLevel` controls server logs separately.
- The API and VLM accept `model.source`, `model.small_backend` and `model.onnx_device`. The global `services.mineru.settings` supplies shared defaults for these fields, logging and update checks. Use `modelsDir` for the shared cache.
- Move `flash`, `render`, `llm_aided` and VLM client settings from global `settings` to `api.settings`. The API's VLM client options are aliases for `api.settings.model.vlm.{server_url,model,http_timeout,max_concurrency}`. Both spellings set the same environment variables. The VLM service selects the engine.
- Doclib settings belong to `programs.mineru.settings.doclib`. The WebUI uses the external API, so configure parsing limits and model preloading on `api`.

For authentication, give each server and its client the appropriate runtime key file. For example, set both `api.apiKeyFile` and `webui.apiKeyFile` to `"/run/secrets/mineru-api"`. Likewise, pair `vlm.apiKeyFile` with `api.vlmApiKeyFile`. The server-side VLM key requires an explicit `llama-cpp` or `vllm` engine. The packaged API server accepts `MINERU_API_KEY` like the WebUI. The units load keys with systemd credentials and keep them out of command arguments.

### Prepare models before startup

`services.mineru.prefetch.enable` adds `mineru-prefetch.service` as a prerequisite for each enabled API or VLM unit. It verifies each selected repository, downloads a missing or invalid repository, and verifies it again. A failure prevents the dependent worker from starting. Starting the worker again retries preparation. The WebUI connects to its configured API independently.

```nix
services.mineru = {
  api.enable = true;
  settings.model.source = "huggingface";
  models.huggingFaceTokenFile = "/run/secrets/mineru-hf-token";
  prefetch = {
    enable = true;
    models = [
      "MinerU-4_models_torch"
      { tier = "basic"; }
      { small_backend = "onnx"; vlm_engine = "llama-cpp"; }
    ];
  };
};
```

Use a registered repository name (or `{ repo = "…"; }`) for one snapshot. A tier/backend selector prepares the repositories MinerU selects for that combination. Omitting its tier selects `standard`. MinerU 4.4.3 supports `basic` and `standard` as model-download tiers. An explicit `tier = "flash"` in this list is an evaluation error.

With the default `prefetch.models = null`, the API prepares the small models for its selected backend. Only an enabled VLM service adds its engine's weights. An explicit list replaces this inferred selection. The prefetcher uses the shared `settings.model.source` and accepts its own `prefetch.extraEnvironment`.

Use `models.environmentFile` for download-specific environment settings such as provider endpoints and proxies. With prefetch enabled, systemd gives this file and the Hugging Face token to the prefetcher and starts inference workers with `MINERU_MODEL_SOURCE=local`. With prefetch disabled, each enabled API or VLM worker receives the configured download settings directly. A configured source of `local` makes preparation verify-only. The Hub reads the token via `HF_TOKEN_PATH`. [Hugging Face Hub environment variables](https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables#hftokenpath)

### Supply a model from Nix

Set `services.mineru.models.packages` to an attribute set keyed by MinerU repository name. Each derivation must expose the complete model snapshot at its output root, including materialized weight files. For example, a flake input exporting a GGUF snapshot can supply it directly.

```nix
services.mineru.models.packages."MinerU2.5-Pro-2605-1.2B-GGUF" =
  inputs.models.packages.${pkgs.stdenv.hostPlatform.system}.mineru-gguf;
```

MinerU's `models verify` reads existing completion metadata. For a raw Nix snapshot the module builds that metadata from the supplied payload, links the files, and runs MinerU's verifier. The store view is mounted read-only at `modelsDir/<repository>` inside the model services. Locks, derived ONNX files, and downloaded repositories use the writable cache. Existing cache contents become visible again when the mount is removed. This works independently of the prefetch option.

### LLM-aided post-processing

Set the endpoint, model, and features in `api.settings.llm_aided`. Supply the key as a runtime file containing the raw bearer token.

```nix
services.mineru = {
  api.enable = true;
  api.llmAidedApiKeyFile = "/run/secrets/mineru-postprocessing";
  api.settings.llm_aided = {
    base_url = "https://llm.example.org/v1";
    model = "my-model";
    features.title_leveling = true;
  };
};
```

systemd loads the file as a credential for the parsing API. Its launcher supplies `MINERU_LLM_AIDED_API_KEY` to the parser and its workers. Restart `mineru-api.service` after rotating the file. The packaged CLI redacts configuration input values from validation errors because the LLM settings can contain the key.

## Verification

For 4.4.3, `nix flake check --no-build --all-systems` passed. The x86_64-linux base package built and passed its package checks. Module evaluation covered the NixOS and Home Manager CLIs, custom XDG directories, package selection, and all eight combinations of enabled services.

On jeta, runtime checks used the installed CLI wrappers and ran the generated service launchers as transient systemd user units. The CLI parsed HTML, passed its settings to the Doclib worker, and reused its token after a restart. The V1 API served Flash tasks, the WebUI recovered when its API came online, and llama.cpp completed an inference request with local GGUF weights. PDF title leveling authenticated to a local mock LLM with a systemd credential. A Standard-tier PDF job used the separate authenticated llama.cpp server and the mock LLM. The API rejected an unauthenticated task request. The generated system units passed `systemd-analyze verify`. Run `nix build .#checks.x86_64-linux.services` to check service options, URL selection, credentials and prefetch settings and build the four unit files.

On topc, systemd user-unit tests exercised model preparation with the base, ROCm, and ROCm-full packages. A local Hugging Face test endpoint rejected the first download and the dependent API stayed stopped. A retry fetched the test files with the configured credential, and subsequent starts reused them offline. The base and ROCm VLM services completed inference with real GGUF weights supplied as a Nix derivation. The ROCm-full test started the Flash API without loading a vLLM inference engine.

### MinerU 4.3.0 results

On x86_64-linux, both the base and ROCm builds passed the six upstream CSV/TSV tests. Both `mineru parse` and `mineru-kit parse` converted a text PDF to Markdown offline with the CPU selected. The document-library service started and stopped from the installed CLI.

On jeta, both builds calibrated the actual OCR model in a fresh worker, with matching CPU and WebGPU token output. The WebGPU provider needs the Vulkan loader on its own ELF runpath because Dawn opens it dynamically. The base build parsed all 15 pages at Basic tier with WebGPU selected for layout, OCR detection and recognition, and formula recognition. The Markdown matched the CPU result byte for byte. The model pipeline took 313 seconds with WebGPU and 139 seconds in the user's CPU run. The aarch64 Linux and Darwin outputs were evaluated only.

Use `MINERU_MODEL_SMALL_BACKEND=onnx` to select the ONNX backend in the ROCm build. Set `MINERU_MODEL_ONNX_DEVICE=auto` for fresh timing-based selection or `MINERU_MODEL_ONNX_DEVICE=gpu` to request WebGPU. Automatic selection requires stable OCR timings and a GPU/CPU median-time ratio of at most 0.80.

## Local package expressions

The flake pins nixpkgs `9c0cfcd82ba0`. The flake overrides Gradio 6.29.0's test dependency to nixpkgs `mcp_1`. MinerU's OpenAI SDK pin is relaxed to use nixpkgs 3.14.1. In 4.3.0, the postprocessing client completed a chat-completion request against a local test endpoint.

| Package | Version | Upstream requirement | In nixpkgs | Required by | Notes |
| --- | --- | --- | --- | --- | --- |
| MinerU | 4.4.3 | Release target | — | CLI and library | Uses the release tag. The upstream license adds terms to Apache 2.0. |
| docvortex | 0.8.7 | >=0.8.6, <0.9 | — | MinerU | Builds the Rust extension from source with the upstream Cargo lock. |
| fastapi-offline | 1.7.7 | >=1.7.7, <2 | — | MinerU | Bundles the local API documentation assets. |
| mathml2omml | 0.0.2 | ==0.0.2 | — | docvortex | MathML to Office Math conversion. |
| metafile-render | 0.3.0 | >=0.3.0, <1 | — | docvortex | WMF and EMF renderer. |
| mineru-llama-cpp | 0.2.1 | >=0.2.1, <1 | — | MinerU | Uses the upstream native wheel with its matching ggml modules and llama-server. |
| mineru-magika | 1.0.3 | >=1.0.3, <1.1 | — | docvortex | Fork that allows the caller to supply ONNX Runtime. |
| mineru-vl-utils | 2.0.9 | >=2.0.9, <3 | — | MinerU | Base VLM utilities. |
| modelscope | 1.40.3 | >=1.39.1 | 1.39.1 | MinerU | Updates the nixpkgs package past CVE-2026-84202. |
| modelscope-hub | 0.7.3 | >=0.7.0 | 0.2.0 | modelscope | Updates the nixpkgs package for the new SDK. |
| onnxruntime-ep-webgpu | 0.4.0 | >=0.4.0, <1 on Linux | — | MinerU | Upstream native provider with the Nix Vulkan loader. |
| pypdf | 7.2.0 | >=5.6.0, <7.3 | 7.3.1 | docvortex | Version 7.3 introduced read-ahead that breaks vector pagination. |
| pypptx-with-oxml | 1.0.3 | >=1.0.3, <2 | — | docvortex | Reuses the python-pptx expression for the upstream-required fork. |
| rl-accel | 0.9.3 | >=0.9.0, <1.1 | — | docvortex via reportlab[accel] | Native ReportLab accelerator. |
| vllm | 0.29.0 | >=0.29.0, <0.31.0 | 0.34.0 | MinerU full variants | Expression from nixpkgs `d630516d3283`, using the upstream-required `outlines-core` 0.2.14. |
