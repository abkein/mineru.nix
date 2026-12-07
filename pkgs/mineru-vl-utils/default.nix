{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  wheel,
  aiofiles,
  httpx,
  httpx-retries,
  loguru,
  pillow,
  pydantic,
  tqdm,
}:

buildPythonPackage (finalAttrs: {
  pname = "mineru-vl-utils";
  version = "2.0.9";
  pyproject = true;

  src = fetchPypi {
    pname = "mineru_vl_utils";
    inherit (finalAttrs) version;
    hash = "sha256-0cgZqdmw4Wdb2BbuONcapn4UB8kZ5oGzO7mQhq+aEsY=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    aiofiles
    httpx
    httpx-retries
    loguru
    pillow
    pydantic
    tqdm
  ];

  pythonImportsCheck = [ "mineru_vl_utils" ];

  meta = {
    description = "Utilities for MinerU vision-language models";
    homepage = "https://github.com/opendatalab/mineru-vl-utils";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.abkein ];
  };
})
