{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # deps
  einops,
  numpy,
  packaging,
  torch,
  transformers,
  triton,

  # optional deps
  tilelang ? null,
  causal-conv1d ? null,
  matplotlib,
  datasets,
  pytest,

  # build
  setuptools,
  wheel,
}:

buildPythonPackage (finalAttrs: {
  pname = "flash-linear-attention";
  version = "0.5.0";
  pyproject = true;
  disabled = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "fla-org";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-2VFsLsutPny7g9bPrqc8y9DtyeKFzz81Nsq7BCvvbNg=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    einops
    numpy
    packaging
    torch
    transformers
    triton
  ];

  optional-dependencies = {
    benchmark = [
      datasets
      matplotlib
    ];
    test = [ pytest ];
  }
  // lib.optionalAttrs (tilelang != null) {
    tilelang = [ tilelang ];
  }
  // lib.optionalAttrs (causal-conv1d != null) {
    conv1d = [ causal-conv1d ];
  };

  pythonImportsCheck = [ "fla" ];

  meta = with lib; {
    description = "Fast Triton-based implementations of causal linear attention";
    homepage = "https://github.com/fla-org/flash-linear-attention";
    license = licenses.mit;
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
