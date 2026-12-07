{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  fastapi,
}:

buildPythonPackage (finalAttrs: {
  pname = "fastapi-offline";
  version = "1.7.7";
  pyproject = true;

  src = fetchPypi {
    pname = "fastapi_offline";
    inherit (finalAttrs) version;
    hash = "sha256-ruq+Z91A+GerD+ZN2N50KUnja6XzrGrrBVuu8nTtkdA=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    fastapi
  ];

  pythonImportsCheck = [ "fastapi_offline" ];

  meta = {
    description = "Serve the FastAPI documentation with local assets";
    homepage = "https://github.com/turettn/fastapi_offline";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.abkein ];
  };
})
