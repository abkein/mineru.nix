{
  lib,
  buildPythonPackage,
  fetchFromGitHub,

  # build
  setuptools,

  # runtime dependencies
  addict,
  matplotlib,
  numpy,
  pyyaml,
  regex,
  rich,
  termcolor,
  yapf,

  # test dependencies
  coverage,
  lmdb,
  parameterized,
  pydantic,
  pytest,
}:

buildPythonPackage (finalAttrs: {
  pname = "mmengine";
  version = "0.11.0rc2";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "open-mmlab";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-T2OIHcvoZzqgkYZmJ0G5xbIwml0HO7wV7av8L/sc+jA=";
  };

  build-system = [ setuptools ];

  postPatch = ''
    # Fix version extraction for pyproject hooks build system
    substituteInPlace setup.py \
      --replace-fail 'version=get_version(),' 'version="${finalAttrs.version}",'
  '';

  dependencies = [
    addict
    matplotlib
    numpy
    pyyaml
    regex
    rich
    termcolor
    yapf
  ];

  nativeCheckInputs = [
    coverage
    lmdb
    parameterized
    pydantic
    pytest
  ];

  pythonImportsCheck = [ "mmengine" ];

  meta = {
    description = "Engine of OpenMMLab projects";
    homepage = "https://github.com/open-mmlab/mmengine";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ abkein ];
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
    pythonVersions = [
      "3.7"
      "3.8"
      "3.9"
      "3.10"
    ];
  };
})
