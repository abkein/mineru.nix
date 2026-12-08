{
  lib,
  stdenv,
  buildPythonPackage,
  fetchFromGitHub,
  makePythonPath,
  python,
  pythonOlder,
  pythonAtLeast,
  setuptools,
  wheel,
  accelerate,
  aiosqlite,
  beautifulsoup4,
  click,
  docvortex,
  fastapi,
  fastapi-offline,
  filelock,
  ftfy,
  gradio,
  hf-xet,
  httpx,
  huggingface-hub,
  jieba,
  json-repair,
  loguru,
  mineru-llama-cpp,
  mineru-vl-utils,
  modelscope,
  numpy,
  onnx,
  onnxruntime,
  onnxruntime-ep-webgpu,
  openai,
  packaging,
  pillow,
  pyclipper,
  pydantic,
  pypdfium2,
  python-multipart,
  pyyaml,
  requests,
  rich,
  safetensors,
  shapely,
  tinycss2,
  tokenizers,
  torch,
  torchvision,
  tqdm,
  transformers,
  typer,
  typing-extensions,
  uvicorn,
  vllm,
  vulkan-loader,
  watchfiles,
  pytestCheckHook,
  writableTmpDirAsHomeHook,
  withVllm ? false,
  withTorch ? withVllm || (stdenv.hostPlatform.isDarwin && stdenv.hostPlatform.isAarch64),
}:
buildPythonPackage (finalAttrs: {
  pname = "mineru";
  version = "4.3.0";
  pyproject = true;
  disabled = pythonOlder "3.11" || pythonAtLeast "3.15";

  src = fetchFromGitHub {
    owner = "opendatalab";
    repo = "MinerU";
    tag = "mineru-${finalAttrs.version}-released";
    hash = "sha256-A7bMEaEFJICeNY4YQ7FDam+dlVh4g2hGtfk5JqBaNdY=";
  };

  build-system = [
    setuptools
    wheel
  ];
  dependencies = [
    aiosqlite
    beautifulsoup4
    click
    docvortex
    fastapi
    fastapi-offline
    filelock
    ftfy
    gradio
    hf-xet
    httpx
    huggingface-hub
    jieba
    json-repair
    loguru
    mineru-llama-cpp
    mineru-vl-utils
    modelscope
    numpy
    onnx
    onnxruntime
    openai
    packaging
    pillow
    pyclipper
    pydantic
    pypdfium2
    python-multipart
    pyyaml
    requests
    rich
    shapely
    tinycss2
    tokenizers
    tqdm
    typer
    typing-extensions
    uvicorn
    watchfiles
  ]
  # Model downloads and OpenAI-compatible endpoints can use a SOCKS proxy.
  ++ httpx.optional-dependencies.socks
  ++ requests.optional-dependencies.socks
  ++ lib.optionals stdenv.hostPlatform.isLinux [ onnxruntime-ep-webgpu ]
  ++ lib.optionals withTorch finalAttrs.passthru.optional-dependencies.torch
  ++ lib.optional withVllm vllm;

  optional-dependencies.torch = [
    torch
    torchvision
    transformers
    accelerate
    safetensors
  ];
  pythonRelaxDeps = [ "openai" ];

  # The CLI starts workers and hardware probes with sys.executable -m mineru...
  makeWrapperArgs = [
    "--prefix"
    "PYTHONPATH"
    ":"
    "${placeholder "out"}/${python.sitePackages}:${makePythonPath finalAttrs.passthru.dependencies}"
  ]
  # MinerU embeds vLLM directly, so its worker needs the CLI's backend environment.
  ++ lib.optionals withVllm (vllm.makeWrapperArgs or [ ])
  # AITER's fallback copies the read-only modes of its installed JIT directory.
  ++ lib.optionals (withVllm && torch.rocmSupport) [
    "--run"
    ''export AITER_JIT_DIR="''${AITER_JIT_DIR:-''${XDG_CACHE_HOME:-$HOME/.cache}/mineru/aiter/${builtins.baseNameOf vllm.outPath}}"''
  ];

  postPatch = lib.optionalString stdenv.hostPlatform.isLinux ''
    substituteInPlace mineru/model/runtime/vulkan.py \
      --replace-fail 'ct.CDLL("libvulkan.so.1")' 'ct.CDLL("${lib.getLib vulkan-loader}/lib/libvulkan.so.1")'
  '';

  nativeCheckInputs = [
    pytestCheckHook
    writableTmpDirAsHomeHook
  ];
  enabledTestPaths = [ "tests/unittest/test_flash_csv.py" ];
  # The upstream pytest defaults generate an HTML coverage report.
  pytestFlags = [
    "-o"
    "addopts="
  ];
  postCheck = ''
    (
      cd "$TMPDIR"
      env -u PYTHONPATH MINERU_MODEL_ONNX_DEVICE=cpu "$out/bin/mineru-kit" hardware info --json > hardware.json
      ${python.interpreter} - <<'PY'
    import json
    with open("hardware.json") as f:
        probes = {p["name"]: p for p in json.load(f)["runtimes"]}
    for name in ("selection", "onnx", "llama-cpp"):
        assert probes[name]["status"] == "ok", probes[name]
    PY
    )
  '';
  pythonImportsCheck = [
    "mineru.cli.main"
    "mineru.kit.main"
    "mineru.parser"
  ];

  meta = {
    description = "Convert documents to Markdown and structured JSON";
    homepage = "https://mineru.net/";
    changelog = "https://github.com/opendatalab/MinerU/releases/tag/${finalAttrs.src.tag}";
    license = {
      shortName = "MinerU";
      fullName = "MinerU Open Source License";
      url = "https://github.com/opendatalab/MinerU/blob/${finalAttrs.src.tag}/LICENSE.md";
      free = false;
    };
    maintainers = [ lib.maintainers.abkein ];
    mainProgram = "mineru";
    inherit (mineru-llama-cpp.meta) platforms;
  };
})
