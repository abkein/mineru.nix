{
  lib,
  fetchPypi,
  buildPythonPackage,
  pythonOlder,

  # deps
  requests,
  pillow,
  av,
  packaging,
  decord,

  # build
  hatchling,

  # tests
  torch,
  torchvision,
}:
buildPythonPackage (finalAttrs: {
  pname = "qwen_vl_utils";
  version = "0.0.14";
  pyproject = true;
  disabled = pythonOlder "3.8";

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-nHytWugDs6EPi7cZTesSrqzdAy+S9CJOiAxzWHpzRq0=";
  };

  build-system = [
    hatchling
  ];

  dependencies = [
    requests
    pillow
    av
    packaging
  ];

  optional-dependencies = {
    decord = [ decord ];
  };

  checkInputs = [
    torch
    torchvision
  ];

  pythonImportsCheck = [ "qwen_vl_utils" ];

  meta = with lib; {
    description = "Qwen Vision Language Model Utils - PyTorch";
    homepage = "https://github.com/QwenLM/Qwen2-VL/tree/main/qwen-vl-utils";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.8"
      "3.9"
      "3.10"
      "3.11"
      "3.12"
      "3.13"
    ];
  };
})
