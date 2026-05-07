{
  lib,
  fetchPypi,
  buildPythonPackage,
  pythonOlder,

  # build-system
  poetry-core,
}:

buildPythonPackage (finalAttrs: {
  pname = "opentelemetry-semantic-conventions-ai";
  version = "0.4.1";
  pyproject = true;
  disable = pythonOlder "3.9";

  src = fetchPypi {
    pname = "opentelemetry_semantic_conventions_ai";
    inherit (finalAttrs) version;
    hash = "sha256-qvWbLyTXRWkhcLlthtfFVg9CRD3PiM7UmunUVC2xkC8=";
  };

  build-system = [ poetry-core ];

  pythonImportsCheck = [ "opentelemetry.semconv_ai" ];

  meta = {
    description = "OpenTelemetry semantic convention extensions for generative AI applications";
    homepage = "https://pypi.org/project/opentelemetry-semantic-conventions-ai/";
    license = lib.licenses.asl20;
  };
})
