{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # dependencies
  tqdm,
  colorlog,
  requests,

  # build-system
  setuptools,
}:
buildPythonPackage (finalAttrs: {
  pname = "robust-downloader";
  version = "0.0.2";
  pyproject = true;
  disable = pythonOlder "3.8";

  src = fetchFromGitHub {
    owner = "fedebotu";
    repo = finalAttrs.pname;
    rev = "${finalAttrs.version}";
    hash = "sha256-UmzfEIPiMtUkOG6sIMYgLxc8YwL5wRgMBRlywqKomv0=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    tqdm
    colorlog
    requests
  ];

  pythonImportsCheck = [ "robust_downloader" ];

  meta = with lib; {
    description = "A Simple Robust Downloader written in Python";
    homepage = "https://github.com/fedebotu/robust-downloader";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    mainProgram = "robust-downloader";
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
