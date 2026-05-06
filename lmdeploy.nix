# Enable Turbomind support for [lmdeploy.nix](lmdeploy.nix) . It should support CODA and ROCm, and ideally ascend, camb and maca.
# Sources are located in [lmdeploy](lmdeploy) — for reference only, don't set the package to use them.
# Nix docs for python packages are available locally in [python.md](python.md) .

{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # build
  cmake-build-extension,
  pybind11,
  setuptools,
  setuptools-scm,

  # runtime
  accelerate,
  aiohttp,
  cloudpickle,
  einops,
  fastapi,
  fire,
  mmengine-lite,
  numpy,
  openai,
  openai-harmony,
  opencv-python-headless,
  partial-json-parser,
  peft,
  pillow,
  prometheus-client,
  protobuf,
  pybase64,
  pydantic,
  pyzmq,
  ray,
  safetensors,
  sentencepiece,
  shortuuid,
  tiktoken,
  torch,
  torchvision,
  transformers,
  uvicorn,
  xgrammar,

  enableFlashLinearAttention ? true,
  flash-linear-attention,

  enableTriton ? true,
  triton,
  tilelang,

  enableLite ? true,
  datasets,
  transformers-stream-generator ? null,

  enableServe ? true,
  timm,
}:
buildPythonPackage (finalAttrs: {
  pname = "lmdeploy";
  version = "0.12.3";
  pyproject = true;
  disabled = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "internlm";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-OI/wBS2ZO63qg5343cZL3FlQZ5JT4RUI5OyJe2GiMgg=";
  };

  build-system = [
    cmake-build-extension
    pybind11
    setuptools
    setuptools-scm
  ];

  dontUseCmakeConfigure = true;

  env.DISABLE_TURBOMIND = "1";

  dependencies = [
    accelerate
    aiohttp
    cloudpickle
    einops
    fastapi
    fire
    mmengine-lite
    numpy
    openai
    openai-harmony
    opencv-python-headless
    partial-json-parser
    peft
    pillow
    prometheus-client
    protobuf
    pybase64
    pydantic
    pyzmq
    ray
    safetensors
    sentencepiece
    shortuuid
    tiktoken
    torch
    torchvision
    transformers
    uvicorn
    xgrammar
  ]
  ++ lib.optionals enableFlashLinearAttention [
    flash-linear-attention
  ]
  ++ lib.optionals enableTriton [
    triton
    tilelang
  ]
  ++ lib.optionals enableLite [
    datasets
  ]
  ++ lib.optionals (enableLite && transformers-stream-generator != null) [
    transformers-stream-generator
  ]
  ++ lib.optionals enableServe [
    timm
  ];

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail "cmake_build_extension" "cmake-build-extension"
    substituteInPlace requirements/build.txt \
      --replace-fail "cmake_build_extension" "cmake-build-extension" \
      --replace-fail "pybind11<=2.13.1" "pybind11"
    substituteInPlace requirements/runtime_cuda.txt \
      --replace-fail "mmengine-lite" "mmengine"
  '';

  pythonRelaxDeps = [
    "peft"
    "torch"
    "torchvision"
  ];

  optional-dependencies = {
    lite = [
      accelerate
      datasets
    ]
    ++ lib.optionals (transformers-stream-generator != null) [
      transformers-stream-generator
    ];

    serve = [
      aiohttp
      prometheus-client
      protobuf
      timm
    ];
  };

  pythonImportsCheck = [
    "lmdeploy"
    "lmdeploy.pytorch"
  ];

  doCheck = false;

  meta = with lib; {
    description = "A toolset for compressing, deploying and serving LLM";
    homepage = "https://github.com/internlm/lmdeploy";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
      "3.13"
    ];
  };
})
