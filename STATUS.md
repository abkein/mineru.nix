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

## Verification

For 4.4.3, `nix flake check --no-build --all-systems` passed. Build and runtime verification are pending.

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
