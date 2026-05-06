{
  lib,
  fetchFromGitHub,
  buildPythonPackage,

  # base deps
  httpx,
  httpx-retries,
  aiofiles,
  pillow,
  pydantic,
  loguru,

  enableTransformers ? true,
  torch,
  transformers,
  accelerate,
  torchvision,

  enableVLLM ? true,
  vllm,

  enableMLX-VLM ? true,
  mlx-vlm,

  enableLMDeploy ? true,
  lmdeploy,
  qwen-vl-utils,

  # build
  setuptools,
}:
buildPythonPackage (finalAttrs: {
  pname = "mineru-vl-utils";
  version = "0.2.6";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "opendatalab";
    repo = finalAttrs.pname;
    rev = "mineru_vl_utils-${finalAttrs.version}-released";
    hash = "sha256-n58bMY5H8HawhN8ev2wAu+r1dXkbLMXKJ4/SGXQ6nkE=";
  };

  build-system = [
    setuptools
  ];

  dependencies =
    [
      httpx
      httpx-retries
      aiofiles
      pillow
      pydantic
      loguru
    ]
    ++ lib.optionals enableTransformers [
      torch
      transformers
      accelerate
      torchvision
    ]
    ++ lib.optionals enableVLLM [
      vllm
    ]
    ++ lib.optionals enableMLX-VLM [
      mlx-vlm
    ]
    ++ lib.optionals enableLMDeploy [
      lmdeploy
      qwen-vl-utils
    ];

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
