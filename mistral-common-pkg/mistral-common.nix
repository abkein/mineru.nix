{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # build-system
  setuptools,
  wheel,

  # dependencies
  pydantic,
  jsonschema,
  typing-extensions,
  tiktoken,
  pillow,
  requests,
  numpy,
  pydantic-extra-types,

  # optional dependencies
  # opencv
  opencv-python-headless,

  # sentencepiece
  sentencepiece,

  # soundfile
  soundfile,

  # soxr
  soxr,

  # guidance
  llguidance,
  jinja2,

  # hf-hub
  huggingface-hub,

  # server
  click,
  fastapi,
  pydantic-settings,
  uvloop,

  # tests
  pytestCheckHook,
  openai,
  uvicorn,
  # pycountry,
}:

buildPythonPackage (finalAttrs: {
  pname = "mistral-common";
  version = "1.11.2";
  pyproject = true;
  disabled = pythonOlder "3.10";

  src = fetchFromGitHub {
    owner = "mistralai";
    repo = finalAttrs.pname;
    tag = "v${finalAttrs.version}";
    hash = "sha256-EXdZcBR61GNye8LqwIqRO8lP1lK6fqPJufWFO9XkkYQ=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    pydantic
    jsonschema
    typing-extensions
    tiktoken
    pillow
    requests
    numpy
    pydantic-extra-types
  ]
  ++ pydantic-extra-types.optional-dependencies.pycountry;

  optional-dependencies = lib.fix (self: {
    opencv = [
      opencv-python-headless
    ];

    sentencepiece = [
      sentencepiece
    ];

    soundfile = [
      soundfile
    ];

    soxr = [
      soxr
    ];

    audio = self.soundfile ++ self.soxr;

    image = self.opencv;

    guidance = [
      llguidance
      jinja2
    ];

    hf-hub = [
      huggingface-hub
    ];

    server = [
      click
      fastapi
      pydantic-settings
    ]
    ++ fastapi.optional-dependencies.standard
    ++ lib.optionals (!(pythonOlder "3.14")) [
      uvloop
    ];

    all = lib.flatten (
      with self;
      [
        opencv
        sentencepiece
        audio
        image
        guidance
        hf-hub
        server
      ]
    );
  });

  pythonImportsCheck = [ "mistral_common" ];

  nativeCheckInputs = [
    pytestCheckHook
    openai
    uvicorn

    # opencv
    opencv-python-headless

    # sentencepiece
    sentencepiece

    # soundfile
    soundfile

    # soxr
    soxr

    # guidance
    llguidance
    jinja2

    # hf-hub
    huggingface-hub

    # server
    click
    fastapi
    pydantic-settings
    uvloop
  ]
  ++ pydantic-extra-types.optional-dependencies.pycountry;

  meta = {
    description = "Tools to help you work with Mistral models";
    homepage = "https://github.com/mistralai/mistral-common";
    changelog = "https://github.com/mistralai/mistral-common/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ bgamari ];
    mainProgram = "mistral_common";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
    pythonVersions = [
      "3.10"
      "3.11"
      "3.12"
      "3.13"
      "3.14"
    ];
  };
})
