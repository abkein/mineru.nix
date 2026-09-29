{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # core dependencies
  setuptools,

  # required dependencies
  matplotlib,
  opencv-python,
  pillow,
  pyyaml,
  requests,
  scipy,
  torch,
  torchvision,
  tqdm,
  psutil,
  py-cpuinfo,
  ultralytics-thop,
  huggingface-hub,
  pandas,
  seaborn,
  albumentations,

  # optional dependencies
  # Export
  onnx,
  openvino,
  coremltools ? null,
  tensorflow,
  tensorflowjs ? null,

  # Explorer
  lancedb,
  duckdb,
  streamlit,

  # Logging
  comet-ml,
  tensorboard,
  dvclive,

  # Extra
  hub-sdk ? null,
  ipython,
  pycocotools,
}:

buildPythonPackage (finalAttrs: {
  pname = "doclayout-yolo";
  version = "0-unstable-2025-05-07";
  pyproject = true;
  disabled = pythonOlder "3.8";

  src = fetchFromGitHub {
    owner = "opendatalab";
    repo = finalAttrs.pname;
    rev = "32a8ec276b3d79bf40561c4bc4b8e21ef32ac6fd";
    sha256 = "sha256-wLCmJuWyw7Gqou7awsHtxqVyr4AN+yJSkF0q3GUSQh8=";
  };

  build-system = [
    setuptools
  ];

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail '"thop>=0.1.1"' '"ultralytics-thop"'
  '';

  dependencies = [
    matplotlib
    opencv-python
    pillow
    pyyaml
    requests
    scipy
    torch
    torchvision
    tqdm
    psutil
    py-cpuinfo
    ultralytics-thop
    huggingface-hub
    pandas
    seaborn
    albumentations
  ];

  optional-dependencies = {
    export = [
      onnx
      openvino
    ]
    ++ lib.optionals (pythonOlder "3.12") [
      coremltools
      tensorflow
      tensorflowjs
    ];
    explorer = [
      lancedb
      duckdb
      streamlit
    ];
    logging = [
      comet-ml
      tensorboard
      dvclive
    ];
    extra = [
      hub-sdk
      ipython
      pycocotools
    ];
  };

  pythonImportsCheck = [ "doclayout_yolo" ];

  meta = with lib; {
    description = "DocLayout-YOLO: an efficient and robust document layout analysis method";
    homepage = "https://github.com/opendatalab/DocLayout-YOLO";
    license = licenses.agpl3Only;
    maintainers = with maintainers; [ abkein ];
    mainProgram = "yolo";
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.8"
      "3.9"
      "3.10"
      "3.11"
      "3.12"
      "3.13"
      "3.14"
    ];
  };
})
