{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # build
  setuptools,

  # runtime dependencies
  addict,
  matplotlib,
  numpy,
  pyyaml,
  rich,
  termcolor,
  yapf,

  # test dependencies
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "mmengine";
  version = "0.11.0rc2";
  pyproject = true;
  disabled = pythonOlder "3.7";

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
    rich
    termcolor
    yapf
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  enabledTestPaths = [
    "tests/test_logging/test_history_buffer.py"
    "tests/test_registry/test_default_scope.py"
    "tests/test_utils/test_manager.py"
  ];

  pythonImportsCheck = [ "mmengine" ];

  meta = with lib; {
    description = "Engine of OpenMMLab projects";
    homepage = "https://github.com/open-mmlab/mmengine";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.7"
      "3.8"
      "3.9"
      "3.10"
    ];
  };
})
