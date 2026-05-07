{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # dependencies
  httpx,
  httpx-retries,
  aiofiles,
  pillow,
  pydantic,
  loguru,

  # optional dependencies
  # transformers
  torch,
  transformers_4,
  accelerate,
  torchvision,

  # vllm
  vllm,

  # mlx-vlm
  mlx-vlm,

  # mldeploy
  # lmdeploy,
  # qwen-vl-utils,

  # build-system
  setuptools,
  wheel,
}:
buildPythonPackage (finalAttrs: {
  pname = "mineru-vl-utils";
  version = "0.2.7";
  pyproject = true;
  disable = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "opendatalab";
    repo = finalAttrs.pname;
    rev = "mineru_vl_utils-${finalAttrs.version}-released";
    hash = "sha256-MGama9N4bZh0LrW/pYR+j29D4gePg7Fo1AEomfNy4jc=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    httpx
    httpx-retries
    aiofiles
    pillow
    pydantic
    loguru
  ];

  optional-dependencies = {
    transformers = [
      torch
      transformers_4
      accelerate
      torchvision
    ];
    vllm = [
      vllm
    ];
    mlx = [
      mlx-vlm
    ];
    # lmdeploy = [
    #   lmdeploy
    #   qwen-vl-utils
    # ];
  };

  postPatch = ''
    substituteInPlace mineru_vl_utils/version.py \
      --replace-fail "0.2.6" "0.2.7"
  '';

  pythonImportsCheck = [ "mineru_vl_utils" ];

  meta = with lib; {
    description = "Utilities for MinerU Vision-Language models";
    homepage = "https://github.com/opendatalab/mineru-vl-utils";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
      "3.13"
    ];
  };
})
