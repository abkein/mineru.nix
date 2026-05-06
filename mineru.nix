{
  lib,
  fetchFromGitHub,
  buildPythonPackage,

  # deps
  boto3,
  click,
  loguru,
  numpy,
  pdfminer-six,
  tqdm,
  requests,
  httpx,
  pillow,
  pypdfium2,
  pypdf,
  reportlab,
  pdftext,
  modelscope,
  huggingface-hub,
  json-repair,
  opencv-python,
  fast-langdetect,
  scikit-image,
  openai,
  beautifulsoup4,
  magika,
  mineru-vl-utils,
  qwen-vl-utils,

  enableVLM ? false,
  torch,
  transformers,
  accelerate,

  enablePipeline ? false,
  matplotlib,
  ultralytics,
  doclayout_yolo,
  dill,
  pyyaml,
  ftfy,
  shapely,
  pyclipper,
  omegaconf,
  torchvision,
  onnxruntime,

  enableAPI ? false,
  fastapi,
  python-multipart,
  uvicorn,

  enableGradio ? false,
  gradio,
  gradio-pdf,

  # build
  setuptools,
}:

buildPythonPackage (finalAttrs: {
  pname = "mineru";
  version = "3.1.6";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "LlmKira";
    repo = finalAttrs.pname;
    rev = "mineru-${finalAttrs.version}-released";
    hash = "sha256-SrMoB1AW0yWhIxIVnzl576xWyjVcIj4rSNHuKiapRZc=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    boto3
    click
    loguru
    numpy
    pdfminer-six
    tqdm
    requests
    httpx
    pillow
    pypdfium2
    pypdf
    reportlab
    pdftext
    modelscope
    huggingface-hub
    json-repair
    opencv-python
    fast-langdetect
    scikit-image
    openai
    beautifulsoup4
    magika
    mineru-vl-utils
    qwen-vl-utils
  ]
  ++ lib.optionals enableVLM [
    torch
    transformers
    accelerate
  ]
  ++ lib.optionals enablePipeline [
    matplotlib
    ultralytics
    doclayout_yolo
    dill
    pyyaml
    ftfy
    shapely
    pyclipper
    omegaconf
    torchvision
    onnxruntime
  ]
  ++ lib.optionals enableAPI [
    fastapi
    python-multipart
    uvicorn
  ]
  ++ lib.optionals enableGradio [
    gradio
    gradio-pdf
  ];

  pythonImportsCheck = [ "mineru" ];

  doCheck = false; # Tests require network access for models

  meta = {
    description = "A practical tool for converting PDF to Markdown";
    homepage = "https://mineru.net/";
    license = lib.licenses.gpl3;
    maintainers = [ ];
    mainProgram = "mineru";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
      "3.13"
    ];
  };
})
