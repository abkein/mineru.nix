{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  wheel,
  pillow,
  pyclipper,
}:

buildPythonPackage (finalAttrs: {
  pname = "metafile-render";
  version = "0.3.0";
  pyproject = true;

  src = fetchPypi {
    pname = "metafile_render";
    inherit (finalAttrs) version;
    hash = "sha256-mHtIOhO0sEjx2V7FmQ8tBv86klUNE7Locd/UiDYXHnc=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    pillow
    pyclipper
  ];

  pythonImportsCheck = [ "metafile_render" ];

  meta = {
    description = "Render Windows metafiles as SVG or raster images";
    homepage = "https://github.com/myhloli/metafile-render";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.abkein ];
  };
})
