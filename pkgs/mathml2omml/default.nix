{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
}:

buildPythonPackage (finalAttrs: {
  pname = "mathml2omml";
  version = "0.0.2";
  pyproject = true;

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-xnsonNCSCMS288T3RlP22G7f2P/0wY5slaevqZlOcyM=";
  };

  build-system = [
    setuptools
  ];

  pythonImportsCheck = [ "mathml2omml" ];

  meta = {
    description = "Convert MathML to Office Math Markup Language";
    homepage = "https://github.com/amedama41/mathml2omml";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.abkein ];
  };
})
