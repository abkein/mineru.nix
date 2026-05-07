{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # deps
  requests,
  robust-downloader,
  fasttext-predict,

  # tests
  pytestCheckHook,

  # build
  pdm-backend,
}:
buildPythonPackage (finalAttrs: {
  pname = "fast-langdetect";
  version = "1.0.0";
  pyproject = true;
  disabled = pythonOlder "3.9";

  src = fetchFromGitHub {
    owner = "LlmKira";
    repo = finalAttrs.pname;
    rev = "pypi_${finalAttrs.version}";
    hash = "sha256-pj46gHG9cjkSjnYc88bSctL/1LAUe0jkBuM/GZWMsUI=";
  };

  build-system = [
    pdm-backend
  ];

  dependencies = [
    robust-downloader
    requests
    fasttext-predict
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  disabledTests = [
    "test_detect"
    "test_real_detection"
  ];

  pythonImportsCheck = [ "fast_langdetect" ];

  meta = with lib; {
    description = "Quickly detect text language and segment language";
    homepage = "https://github.com/LlmKira/fast-langdetect";
    license = licenses.mit;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.9"
      "3.10"
      "3.11"
      "3.12"
      "3.13"
      "3.14"
    ];
  };
})
