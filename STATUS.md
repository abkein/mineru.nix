# MinerU 4.3.0

Build the base package with `nix build`. The output contains both the `mineru` CLI and `mineru-kit` for direct local parsing. For example, `./result/bin/mineru-kit parse input.pdf --tier flash -o output.md` writes Markdown. Model-backed PDF parsing needs weights at runtime. Use `./result/bin/mineru-kit models download --tier standard` to prepare them.

On Linux the base package uses ONNX Runtime for the small models and llama.cpp for the vision-language model. Set `MINERU_MODEL_ONNX_DEVICE=cpu` to select CPU inference. With default device settings the Linux build can also use Vulkan through the ONNX WebGPU plugin and llama.cpp. Upstream's x86_64 llama.cpp wheel requires an x86-64-v3 CPU, including AVX2. [Upstream device selection](https://github.com/opendatalab/MinerU/blob/mineru-4.3.0-released/docs/en/usage/tiers.md) · [llama.cpp wheel requirements](https://github.com/opendatalab/mineru-llama-cpp/tree/v0.2.1#readme)

The experimental `mineru-rocm` output adds the upstream Torch extra with nixpkgs ROCm support on x86_64-linux. It evaluates, and building it requires compiling PyTorch. The 3.x `mineru-all` output has been retired. The Linux 4.3.0 `full` extra requires vLLM >=0.19.1 and <0.31.0, while the pinned nixpkgs has 0.34.0.

## Verification

On x86_64-linux, the base package passed the six upstream CSV/TSV tests. Both `mineru parse` and `mineru-kit parse` converted a text PDF to Markdown offline with the CPU selected. The document-library service started and stopped from the installed CLI. Model-backed OCR and VLM parsing remain untested.

On jeta, ONNX Runtime executed a test graph on the CPU and on the Radeon 780M through WebGPU. The ONNX profiles confirmed the provider for each run. The llama.cpp device probe also found the Radeon through Vulkan. The aarch64 Linux and Darwin outputs were evaluated only.

## Local package expressions

Versions refer to the nixpkgs revision in the system flake lock. The flake overrides Gradio 6.29.0's test dependency to nixpkgs `mcp_1`. MinerU's OpenAI SDK pin is relaxed to use nixpkgs 3.14.1. Its postprocessing client completed a chat-completion request against a local test endpoint.

| Package | Version | Upstream requirement | In nixpkgs | Required by | Notes |
| --- | --- | --- | --- | --- | --- |
| MinerU | 4.3.0 | Release target | — | CLI and library | Built from the release tag. The upstream license adds terms to Apache 2.0. |
| docvortex | 0.7.2 | >=0.7.2, <0.8 | — | MinerU | Builds the Rust extension from source with the upstream Cargo lock. |
| fastapi-offline | 1.7.7 | >=1.7.7, <2 | — | MinerU | Bundles the local API documentation assets. |
| mathml2omml | 0.0.2 | ==0.0.2 | — | docvortex | MathML to Office Math conversion. |
| metafile-render | 0.3.0 | >=0.3.0, <1 | — | docvortex | WMF and EMF renderer. |
| mineru-llama-cpp | 0.2.1 | >=0.2.1, <1 | — | MinerU | Uses the upstream native wheel with its matching ggml modules and llama-server. |
| mineru-magika | 1.0.3 | >=1.0.3, <1.1 | — | docvortex | Fork that allows the caller to supply ONNX Runtime. |
| mineru-vl-utils | 2.0.9 | >=2.0.9, <3 | — | MinerU | Base VLM utilities. |
| modelscope | 1.40.3 | >=1.39.1 | 1.39.1 | MinerU | Updates the nixpkgs package past CVE-2026-84202. |
| modelscope-hub | 0.7.3 | >=0.7.0 | 0.2.0 | modelscope | Updates the nixpkgs package for the new SDK. |
| onnxruntime-ep-webgpu | 0.4.0 | >=0.4.0, <1 on Linux | — | MinerU | Upstream native provider with the Nix Vulkan loader. |
| pypptx-with-oxml | 1.0.3 | >=1.0.3, <2 | — | docvortex | Reuses the python-pptx expression for the upstream-required fork. |
| rl-accel | 0.9.3 | >=0.9.0, <1.1 | — | docvortex via reportlab[accel] | Native ReportLab accelerator. |
