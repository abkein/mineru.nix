{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # deps
  pypdfium2,
  pydantic,
  pydantic-settings,
  click,
  numpy,

  # tests
  pytestCheckHook,

  # build
  poetry-core,
}:
buildPythonPackage (finalAttrs: {
  pname = "pdftext";
  version = "0.6.3";
  pyproject = true;
  disabled = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "datalab-to";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-EGVjzjDWtdcEPX//cOm5+xm9FvX0aP+h6fsD25hC8gA=";
  };

  build-system = [
    poetry-core
  ];

  dependencies = [
    pypdfium2
    pydantic
    pydantic-settings
    click
  ];

  pythonRelaxDeps = [
    "pypdfium2"
  ];

  nativeCheckInputs = [
    pytestCheckHook
    numpy
  ];

  pythonImportsCheck = [ "pdftext" ];

  meta = with lib; {
    description = "Extract structured text from pdfs quickly";
    homepage = "https://github.com/VikParuchuri/pdftext";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    mainProgram = "pdftext";
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
    ];
  };
})
