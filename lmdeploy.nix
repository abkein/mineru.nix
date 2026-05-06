{
  lib,
  stdenv,
  symlinkJoin,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # build
  cmake,
  cmake-build-extension,
  ninja,
  pybind11,
  setuptools,
  setuptools-scm,
  which,

  # runtime
  accelerate,
  aiohttp,
  cloudpickle,
  einops,
  fastapi,
  fire,
  mmengine,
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

  # cuda
  autoAddDriverRunpath,
  cudaPackages,

  # rocm
  rocmPackages,

  # optional non-CUDA device integrations
  dlinfer-ascend ? null,
  dlinfer-camb ? null,
  dlinfer-maca ? null,
  torch-npu ? null,

  cudaSupport ? torch.cudaSupport or false,
  rocmSupport ? torch.rocmSupport or false,
  enableAscend ? false,
  enableCamb ? false,
  enableMaca ? false,
  targetDevice ?
    if rocmSupport then
      "rocm"
    else if enableAscend then
      "ascend"
    else if enableCamb then
      "camb"
    else if enableMaca then
      "maca"
    else
      "cuda",
  enableTurbomind ? cudaSupport && targetDevice == "cuda",
  cudaArchitectures ? cudaPackages.flags.cmakeCudaArchitecturesString or null,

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
let
  selectedBackendCount = lib.length (
    lib.filter (enabled: enabled) [
      rocmSupport
      enableAscend
      enableCamb
      enableMaca
    ]
  );

  buildTurbomind = enableTurbomind && targetDevice == "cuda";

  cudaToolkit = symlinkJoin {
    name = "lmdeploy-cuda-toolkit";
    paths = with cudaPackages; [
      cuda_cccl
      cuda_cudart
      cuda_nvcc
      cuda_nvtx
      libcublas
      libcurand
      (lib.getOutput "stubs" cuda_cudart)
    ];
  };

  fmt = fetchFromGitHub {
    owner = "fmtlib";
    repo = "fmt";
    rev = "11.1.4";
    hash = "sha256-sUbxlYi/Aupaox3JjWFqXIjcaQa0LFjclQAOleT+FRA=";
  };

  cutlass = fetchFromGitHub {
    owner = "NVIDIA";
    repo = "cutlass";
    rev = "v3.9.2";
    hash = "sha256-teziPNA9csYvhkG5t2ht8W8x5+1YGGbHm8VKx4JoxgI=";
  };

  yaml-cpp = fetchFromGitHub {
    owner = "jbeder";
    repo = "yaml-cpp";
    rev = "65c1c270dbe7eec37b2df2531d7497c4eea79aee";
    hash = "sha256-NezfC93oUjE/oWRapRG/g91iJoCBSguqiesCoalTulE=";
  };

  xgrammar-src = fetchFromGitHub {
    owner = "mlc-ai";
    repo = "xgrammar";
    rev = "840967751751d17b60a0db3f7d7f12758cbf15be";
    hash = "sha256-Xiawf/X49yqRxEsnGvgUladYQnIroOhgeCxBxi/Afl8=";
    fetchSubmodules = true;
  };

  turbomindCmakeArgs = [
    (lib.cmakeFeature "CUDAToolkit_ROOT" "${cudaToolkit}")
    (lib.cmakeFeature "CUDA_TOOLKIT_ROOT_DIR" "${cudaToolkit}")
    (lib.cmakeFeature "CMAKE_CUDA_COMPILER" "${lib.getExe cudaPackages.cuda_nvcc}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_FMT" "${fmt}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_REPO-CUTLASS" "${cutlass}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_YAML-CPP" "${yaml-cpp}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_XGRAMMAR" "${xgrammar-src}")
  ]
  ++ lib.optionals (cudaArchitectures != null && cudaArchitectures != "") [
    (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" cudaArchitectures)
  ];

  effectiveStdenv = if buildTurbomind then cudaPackages.backendStdenv else torch.stdenv or stdenv;
in
assert lib.assertMsg (
  !(cudaSupport && rocmSupport)
) "lmdeploy: CUDA and ROCm support are mutually exclusive";
assert lib.assertMsg (
  selectedBackendCount <= 1
) "lmdeploy: at most one of rocmSupport, enableAscend, enableCamb, and enableMaca can be enabled";
assert lib.assertMsg (
  !enableTurbomind || targetDevice == "cuda"
) "lmdeploy: TurboMind is only built by upstream for LMDEPLOY_TARGET_DEVICE=cuda";
assert lib.assertMsg (
  targetDevice != "ascend" || (dlinfer-ascend != null && torch-npu != null)
) "lmdeploy: Ascend support requires dlinfer-ascend and torch-npu packages";
assert lib.assertMsg (
  targetDevice != "camb" || dlinfer-camb != null
) "lmdeploy: CAMB support requires a dlinfer-camb package";
assert lib.assertMsg (
  targetDevice != "maca" || dlinfer-maca != null
) "lmdeploy: MACA support requires a dlinfer-maca package";
buildPythonPackage.override { stdenv = effectiveStdenv; } (finalAttrs: {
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

  nativeBuildInputs = [
    cmake
    ninja
    which
  ]
  ++ lib.optionals buildTurbomind [
    autoAddDriverRunpath
    cudaPackages.cuda_nvcc
  ]
  ++ lib.optionals rocmSupport [
    rocmPackages.clr
  ];

  buildInputs =
    lib.optionals buildTurbomind (
      with cudaPackages;
      [
        cuda_cudart
        cuda_nvtx
        libcublas
        libcurand
        nccl
      ]
    )
    ++ lib.optionals rocmSupport [
      rocmPackages.clr
    ];

  env = {
    LMDEPLOY_TARGET_DEVICE = targetDevice;
    DISABLE_TURBOMIND = if buildTurbomind then "0" else "1";
  }
  // lib.optionalAttrs buildTurbomind {
    CUDA_HOME = "${cudaToolkit}";
    CUDA_PATH = "${cudaToolkit}";
    CUDACXX = "${lib.getExe cudaPackages.cuda_nvcc}";
    CUDAToolkit_ROOT = "${cudaToolkit}";
    CUDA_TOOLKIT_ROOT_DIR = "${cudaToolkit}";
    LMDEPLOY_CMAKE_ARGS = lib.concatStringsSep " " turbomindCmakeArgs;
    NCCL_ROOT = "${cudaPackages.nccl}";
  }
  // lib.optionalAttrs rocmSupport {
    ROCM_PATH = "${rocmPackages.clr}";
  };

  dependencies = [
    accelerate
    aiohttp
    cloudpickle
    einops
    fastapi
    fire
    mmengine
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
  ++ lib.optionals (targetDevice == "cuda" && enableFlashLinearAttention) [
    flash-linear-attention
  ]
  ++ lib.optionals (targetDevice == "cuda" && enableTriton) [
    triton
    tilelang
  ]
  ++ lib.optionals (targetDevice == "ascend") [
    dlinfer-ascend
    torch-npu
  ]
  ++ lib.optionals (targetDevice == "camb") [
    dlinfer-camb
  ]
  ++ lib.optionals (targetDevice == "maca") [
    dlinfer-maca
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
    for req in requirements/runtime_*.txt; do
      substituteInPlace "$req" \
        --replace-fail "mmengine-lite" "mmengine"
    done
    substituteInPlace setup.py \
      --replace-fail "extra_deps = get_turbomind_deps()" "extra_deps = []" \
      --replace-fail \
        "            ]," \
        "            ] + os.getenv(\"LMDEPLOY_CMAKE_ARGS\", \"\").split(),"
  '';

  pythonRelaxDeps = [
    "accelerate"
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

  passthru = {
    inherit
      cudaSupport
      rocmSupport
      enableAscend
      enableCamb
      enableMaca
      enableTurbomind
      targetDevice
      buildTurbomind
      ;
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
