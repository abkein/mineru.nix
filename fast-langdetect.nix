{
  lib,
  fetchFromGitHub,
  buildPythonPackage,

  # deps
  requests,
  robust-downloader,
  fasttext-predict,

  # build
  pdm-backend,
}:
buildPythonPackage (finalAttrs: {
  pname = "fast-langdetect";
  version = "1.0.0";
  pyproject = true;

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

  pythonImportsCheck = [ "fast_langdetect" ];

  meta = {
    description = "Quickly detect text language and segment language";
    homepage = "https://github.com/LlmKira/fast-langdetect";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ abkein ];
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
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
