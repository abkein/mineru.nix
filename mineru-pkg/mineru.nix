{
  lib,
  stdenv,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # dependencies
  pdfminer-six,
  pypdf,
  opencv-python,
  python-docx,
  python-pptx,
  mammoth,
  pylatexenc,
  lxml,
  pandas,
  openpyxl,
  fastapi,
  python-multipart,
  uvicorn,
  boto3,
  click,
  loguru,
  numpy,
  tqdm,
  requests,
  httpx,
  pillow,
  pypdfium2,
  reportlab,
  pdftext,
  modelscope,
  huggingface-hub_0,
  json-repair,
  fast-langdetect,
  scikit-image,
  openai,
  beautifulsoup4,
  magika,
  mineru-vl-utils,
  qwen-vl-utils,

  # optional dependencies
  # vlm
  torch,
  transformers_4,
  accelerate,

  # vllm
  vllm,

  # lmdeploy
  # lmdeploy ? null,

  # mlx-vlm
  mlx,
  mlx-vlm,
  albumentations,

  #pipeline
  dill,
  pyyaml,
  ftfy,
  shapely,
  pyclipper,
  omegaconf,
  torchvision,
  onnxruntime,

  # gradio
  gradio,
  gradio-pdf,

  # build-system
  setuptools,
  wheel,
}:

buildPythonPackage (finalAttrs: {
  pname = "mineru";
  version = "3.1.7";
  pyproject = true;
  disable = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "opendatalab";
    repo = finalAttrs.pname;
    rev = "mineru-${finalAttrs.version}-released";
    hash = "sha256-0167RTUI/ITW+zryVPHJWczr574GDLpL9/uZDdWdTDU=";
  };

  patches = [
    ./0001-fix-mineru-vllm-cpu-defaults.patch
  ];

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    pdfminer-six
    pypdf
    opencv-python
    python-docx
    python-pptx
    mammoth
    pylatexenc
    lxml
    pandas
    openpyxl
    fastapi
    python-multipart
    uvicorn
    boto3
    click
    loguru
    numpy
    tqdm
    requests
    httpx
    pillow
    pypdfium2
    reportlab
    pdftext
    modelscope
    huggingface-hub_0
    json-repair
    fast-langdetect
    scikit-image
    openai
    beautifulsoup4
    magika
    mineru-vl-utils
    qwen-vl-utils
  ]
  ++ mineru-vl-utils.optional-dependencies.transformers;

  optional-dependencies =
    let
      vlmExtra = [
        torch
        transformers_4
        accelerate
      ];
      vllmExtra = [
        vllm
      ]
      ++ mineru-vl-utils.optional-dependencies.vllm;
      # lmdeployExtra = [
      #   lmdeploy
      # ];
      mlxExtra = [
        mlx-vlm
        mlx
      ]
      ++ mineru-vl-utils.optional-dependencies.mlx;
      pipelineExtra = [
        dill
        pyyaml
        ftfy
        shapely
        pyclipper
        omegaconf
        torch
        torchvision
        transformers_4
        onnxruntime
        albumentations
      ];
      gradioExtra = [
        gradio
        gradio-pdf
      ];
      coreExtra = vlmExtra ++ pipelineExtra ++ gradioExtra;
    in
    {
      vlm = vlmExtra;
      vllm = vllmExtra;
      # lmdeploy = lmdeployExtra;
      mlx = mlxExtra;
      pipeline = pipelineExtra;
      gradio = gradioExtra;
      core = coreExtra;
      all =
        coreExtra
        ++ lib.optionals stdenv.hostPlatform.isDarwin mlxExtra
        ++ lib.optionals stdenv.hostPlatform.isLinux vllmExtra;
      # ++ lib.optionals stdenv.hostPlatform.isWindows lmdeployExtra;
    };

  pythonRelaxDeps = [
    "fast-langdetect"
  ];

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail "'pypptx-with-oxml>=1.0.3,<2'" '"python-pptx"'
    substituteInPlace mineru/version.py \
      --replace-fail '__version__ = "3.1.6"' '__version__ = "${finalAttrs.version}"'
  '';

  pythonImportsCheck = [ "mineru" ];

  meta = with lib; {
    description = "A practical tool for converting PDF to Markdown";
    homepage = "https://mineru.net/";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    mainProgram = "mineru";
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
      "3.13"
    ];
  };
})
