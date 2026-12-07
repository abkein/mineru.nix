{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  rustPlatform,
  cargo,
  rustc,
  setuptools,
  setuptools-rust,
  wheel,
  beautifulsoup4,
  click,
  fonttools,
  ftfy,
  latex2mathml,
  loguru,
  lxml,
  mammoth,
  mathml2omml,
  metafile-render,
  mineru-magika,
  nh3,
  numpy,
  olefile,
  onnxruntime,
  openpyxl,
  pillow,
  pydantic,
  pylatexenc,
  pypdf,
  pypdfium2,
  pypptx-with-oxml,
  python-docx,
  reportlab,
  resvg-py,
  rl-accel,
  ziamath,
}:
buildPythonPackage (finalAttrs: {
  pname = "docvortex";
  version = "0.7.2";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "myhloli";
    repo = "DocVortex";
    tag = "v${finalAttrs.version}";
    hash = "sha256-qghsNyWhJgpYxb1BuVZ97mu7UEXfFrHX7FWBsZevGiU=";
  };

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    hash = "sha256-0Z4LC2DbdiXj1v9dvUjbCAK/9rGM9Ttjs8KpxSWKc9M=";
  };

  nativeBuildInputs = [
    cargo
    rustc
    rustPlatform.cargoSetupHook
  ];
  build-system = [
    setuptools
    setuptools-rust
    wheel
  ];
  dependencies = [
    beautifulsoup4
    click
    fonttools
    ftfy
    latex2mathml
    loguru
    lxml
    mammoth
    mathml2omml
    metafile-render
    mineru-magika
    nh3
    numpy
    olefile
    onnxruntime
    openpyxl
    pillow
    pydantic
    pylatexenc
    pypdf
    pypdfium2
    pypptx-with-oxml
    python-docx
    reportlab
    resvg-py
    rl-accel
    ziamath
  ];
  pythonImportsCheck = [
    "docvortex._native"
    "docvortex.document.detection"
  ];

  meta = {
    description = "Multi-format document parsing and conversion engine";
    homepage = "https://github.com/myhloli/DocVortex";
    license = with lib.licenses; [
      mit
      asl20
      bsd3
    ];
    maintainers = [ lib.maintainers.abkein ];
    mainProgram = "docvortex";
  };
})
