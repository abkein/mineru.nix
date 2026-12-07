{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  wheel,
}:

buildPythonPackage (finalAttrs: {
  pname = "rl-accel";
  version = "0.9.3";
  pyproject = true;

  src = fetchPypi {
    pname = "rl_accel";
    inherit (finalAttrs) version;
    hash = "sha256-Hw+P4uOg5DA/sqVoSL1wljNXvHpib28mOCs1S5Xv9Ak=";
  };

  build-system = [
    setuptools
    wheel
  ];

  pythonImportsCheck = [ "_rl_accel" ];

  meta = {
    description = "Native accelerator for ReportLab";
    homepage = "https://www.reportlab.com";
    license = lib.licenses.bsd3;
    maintainers = [ lib.maintainers.abkein ];
  };
})
