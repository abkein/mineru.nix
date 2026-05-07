{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # build-system
  setuptools,
  wheel,

  # dependencies
  jsonschema,
  numpy,
  opencv-python-headless,
  pillow,
  pydantic,
  pydantic-extra-types,
  requests,
  sentencepiece,
  tiktoken,
  typing-extensions,
  llguidance,
  jinja2,
  uvloop,

  # tests
  click,
  fastapi,
  huggingface-hub,
  openai,
  pycountry,
  pydantic-settings,
  pytestCheckHook,
  soundfile,
  soxr,
  uvicorn,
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
    jsonschema
    numpy
    opencv-python-headless
    pillow
    pydantic
    pydantic-extra-types
    requests
    sentencepiece
    tiktoken
    typing-extensions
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
    click
    fastapi
    huggingface-hub
    openai
    pycountry
    pydantic-settings
    pytestCheckHook
    soundfile
    soxr
    uvicorn
  ];

  disabledTests = [
    # Require internet
    "test_download_gated_image"
    "test_image_encoder_formats"
    "test_image_processing"

    # AssertionError: Regex pattern did not match.
    "test_from_url"

    # AssertionError, Extra items in the right set
    "test_openai_chat_fields"
  ];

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
