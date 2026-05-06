{
  lib,
  stdenv,
  symlinkJoin,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # deps
  apache-tvm-ffi,
  cloudpickle,
  ml-dtypes,
  numpy,
  psutil,
  torch,
  torch-c-dlpack-ext,
  tqdm,
  typing-extensions,
  z3-solver,
  # Darwin
  setuptools,

  # vis
  matplotlib,
  # cuda
  autoAddDriverRunpath,
  cudaPackages,
  # rocm
  rocmPackages,

  # build
  cmake,
  cython,
  ninja,
  scikit-build-core,
  patchelf,
  wheel,

  cudaSupport ? torch.cudaSupport or false,
  rocmSupport ? torch.rocmSupport or false,
  metalSupport ? stdenv.hostPlatform.isDarwin,
  cudaArchitectures ? cudaPackages.flags.cmakeCudaArchitecturesString or null,
  z3Support ? false,
  useCudaStubs ? true,
  useHipStubs ? true,
}:

assert lib.assertMsg (
  !(cudaSupport && rocmSupport)
) "tilelang: CUDA and ROCm support are mutually exclusive";
assert lib.assertMsg (
  !cudaSupport || stdenv.hostPlatform.isLinux
) "tilelang: CUDA support is only packaged on Linux";
assert lib.assertMsg (
  !rocmSupport || stdenv.hostPlatform.isLinux
) "tilelang: ROCm support is only packaged on Linux";

let
  cudaToolkit = symlinkJoin {
    name = "tilelang-cuda-toolkit";
    paths = with cudaPackages; [
      cuda_nvcc
      cuda_cccl
      cuda_cudart
      cuda_nvrtc
      (lib.getOutput "stubs" cuda_cudart)
    ];
  };

  effectiveStdenv = if cudaSupport then cudaPackages.backendStdenv else stdenv;
in
buildPythonPackage.override { stdenv = effectiveStdenv; } (finalAttrs: {
  pname = "tilelang";
  version = "0.1.9";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "tile-ai";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-BwXAnczdaK+U45mmMFT1xtl1ArdIutMx/NNk5u9qtU0=";
    fetchSubmodules = true;
  };

  build-system = [
    cython
    scikit-build-core
    z3-solver
    wheel
  ];

  dontUseCmakeConfigure = true;
  enableParallelBuilding = true;

  nativeBuildInputs = [
    cmake
    ninja
  ]
  ++ lib.optionals effectiveStdenv.hostPlatform.isLinux [
    patchelf
  ]
  ++ lib.optionals cudaSupport [
    autoAddDriverRunpath
    cudaPackages.cuda_nvcc
  ]
  ++ lib.optionals rocmSupport [
    rocmPackages.clr
  ];

  buildInputs =
    lib.optionals cudaSupport (
      with cudaPackages;
      [
        cuda_cccl
        cuda_cudart
        cuda_nvrtc
      ]
    )
    ++ lib.optionals rocmSupport [
      rocmPackages.clr
    ];

  dependencies = [
    apache-tvm-ffi
    cloudpickle
    ml-dtypes
    numpy
    psutil
    torch
    tqdm
    typing-extensions
    z3-solver
  ]
  ++ z3-solver.requiredPythonModules
  ++ lib.optionals effectiveStdenv.hostPlatform.isDarwin [
    setuptools
  ]
  ++ lib.optionals (pythonOlder "3.14" && !rocmSupport) [
    torch-c-dlpack-ext
  ];

  postPatch =
    let
      # Escape single quotes for bash substitution
      old = "z3-solver>=4.13.0,<4.15.5";
      new = "z3-solver>=4.13.0";
    in
    ''
        awk '
          /^\[build-system\]/ { in_build_system = 1 }
          /^\[/ && $0 != "[build-system]" { in_build_system = 0 }
          in_build_system && /"z3-solver/ { next }
          in_build_system && /"patchelf/ { next }
          { print }
        ' pyproject.toml > pyproject.toml.new
      mv pyproject.toml.new pyproject.toml
      substituteInPlace pyproject.toml --replace-fail "${old}" "${new}"
      substituteInPlace version_provider.py \
        --replace-fail \
          '["git", "rev-parse", "HEAD"]' \
          '["false"]'
    '';

  pythonRemoveDeps = [
    # z3-solver does not provide dist-info in nixpkgs.
    "z3-solver"
  ]
  ++ lib.optionals rocmSupport [
    # Upstream notes that this optional acceleration package expects CUDA libs.
    "torch-c-dlpack-ext"
  ];

  cmakeFlags = [
    "-DUSE_CUDA=${if cudaSupport then cudaToolkit else "OFF"}"
    "-DUSE_ROCM=${if rocmSupport then rocmPackages.clr else "OFF"}"
    "-DUSE_METAL=${if metalSupport then "ON" else "OFF"}"
    "-DUSE_Z3=${if z3Support then "ON" else "OFF"}"
    "-DUSE_PYPI_Z3=${if z3Support then "ON" else "OFF"}"
    (lib.cmakeBool "TILELANG_USE_CUDA_STUBS" useCudaStubs)
    (lib.cmakeBool "TILELANG_USE_HIP_STUBS" useHipStubs)
  ]
  ++ lib.optionals cudaSupport (
    [
      (lib.cmakeFeature "CUDAToolkit_ROOT" "${cudaToolkit}")
      (lib.cmakeFeature "CMAKE_CUDA_COMPILER" "${lib.getExe cudaPackages.cuda_nvcc}")
    ]
    ++ lib.optionals (cudaArchitectures != null && cudaArchitectures != "") [
      (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" cudaArchitectures)
    ]
  );

  env = {
    NO_VERSION_LABEL = "1";
    NO_GIT_VERSION = "1";
    TILELANG_CACHE_DIR = "/tmp/tilelang-cache";
    TILELANG_TMP_DIR = "/tmp/tilelang-cache/tmp";
  }
  // lib.optionalAttrs cudaSupport {
    CUDA_HOME = "${cudaToolkit}";
    CUDAToolkit_ROOT = "${cudaToolkit}";
  }
  // lib.optionalAttrs rocmSupport {
    ROCM_PATH = "${rocmPackages.clr}";
  };

  optional-dependencies = {
    fp4 = [ ml-dtypes ];
    vis = [ matplotlib ];
  };

  passthru = {
    optional-dependencies = finalAttrs.optional-dependencies;
    inherit
      cudaSupport
      rocmSupport
      metalSupport
      z3Support
      ;
  };

  doCheck = false;

  pythonImportsCheck = [ "tilelang" ];

  meta = with lib; {
    description = "A tile level programming language to generate high performance code";
    homepage = "https://github.com/tile-ai/tilelang";
    license = licenses.mit;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.9"
      "3.10"
      "3.11"
      "3.12"
      "3.13"
      "3.14"
    ];
  };
})
