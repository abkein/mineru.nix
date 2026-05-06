{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # build
  setuptools,

  # deps
  numpy,
  torch,
}:

buildPythonPackage (finalAttrs: {
  pname = "thop";
  version = "2.0.19";
  pyproject = true;
  disabled = pythonOlder "3.8";

  src = fetchFromGitHub {
    owner = "ultralytics";
    repo = finalAttrs.pname;
    rev = "v2.0.19";
    sha256 = "sha256-icBfJagsK2DabMC8xgWNT1o3EdDGL+U2UyIf/LfugYc=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    numpy
    torch
  ];

  pythonImportsCheck = [ "thop" ];

  meta = with lib; {
    description = "Ultralytics THOP package for fast computation of PyTorch model FLOPs and parameters.";
    homepage = "https://ultralytics.com";
    license = licenses.agpl3;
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
