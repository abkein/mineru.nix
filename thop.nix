{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # build
  setuptools,
  wheel,

  # deps
  numpy,
  torch,
}:

buildPythonPackage (finalAttrs: {
  pname = "ultralytics-thop";
  version = "2.0.19";
  pyproject = true;
  disabled = pythonOlder "3.8";

  src = fetchFromGitHub {
    owner = "ultralytics";
    repo = "thop";
    rev = "v2.0.19";
    sha256 = "sha256-icBfJagsK2DabMC8xgWNT1o3EdDGL+U2UyIf/LfugYc=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    numpy
    torch
  ];

  pythonImportsCheck = [ "thop" ];

  meta = with lib; {
    description = "Ultralytics THOP package for fast computation of PyTorch model FLOPs and parameters.";
    homepage = "https://ultralytics.com";
    license = licenses.agpl3Only;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.8"
      "3.9"
      "3.10"
      "3.11"
      "3.12"
      "3.13"
      "3.14"
    ];
  };
})
