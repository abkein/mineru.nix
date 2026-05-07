{
  lib,
  fetchFromGitHub,
  buildPythonPackage,
  pythonOlder,

  # build
  setuptools,
  pybind11,
  wheel,
}:
buildPythonPackage (finalAttrs: {
  pname = "fasttext-predict";
  version = "0.9.2.4";
  pyproject = true;
  disabled = pythonOlder "3.9";

  src = fetchFromGitHub {
    owner = "searxng";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-6N5DqzxQh6ualu4Mpa02c+jsSKfZdyUeQJlQnTIZupc=";
  };

  build-system = [
    setuptools
    pybind11
    wheel
  ];

  pythonImportsCheck = [ "fasttext" ];

  meta = {
    description = "fasttext with wheels and no external dependency, but only the predict method";
    homepage = "https://github.com/searxng/fasttext-predict";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ abkein ];
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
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
