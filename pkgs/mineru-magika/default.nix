{
  lib,
  buildPythonPackage,
  fetchPypi,
  hatchling,
  click,
  numpy,
  onnxruntime,
}:

buildPythonPackage (finalAttrs: {
  pname = "mineru-magika";
  version = "1.0.3";
  pyproject = true;

  src = fetchPypi {
    pname = "mineru_magika";
    inherit (finalAttrs) version;
    hash = "sha256-IoNRKZ6KjD+FI+WKjUw3JvF2vpBkIKVZi/eRkp9mhg4=";
  };

  build-system = [
    hatchling
  ];

  dependencies = [
    click
    numpy
    onnxruntime
  ];

  pythonImportsCheck = [ "magika" ];

  meta = {
    description = "Magika file type detector with caller-managed ONNX Runtime";
    homepage = "https://github.com/myhloli/mineru-magika";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.abkein ];
  };
})
