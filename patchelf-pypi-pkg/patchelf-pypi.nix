{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  pythonOlder,

  # tests
  importlib-metadata,
  pytest,

  # build
  autoconf,
  automake,
  setuptools-scm,
  ninja,
  cmake,
  scikit-build-core,
  wheel,
}:
buildPythonPackage (finalAttrs: {
  pname = "patchelf-pypi";
  version = "0.15.5.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "mayeut";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-fL2ZCrmn2Q+DEn0ykyTuS6cGlooQkrelsXbLPyuxPV4=";
    fetchSubmodules = true;
  };

  patches = [
    ./CMakeLists.txt.patch
  ];

  dontUseCmakeConfigure = true;

  build-system = [
    scikit-build-core
    setuptools-scm
    ninja
    cmake
    wheel
  ];

  nativeBuildInputs = [
    autoconf
    automake
  ];

  nativeCheckInputs = [
    pytest
  ]
  ++ lib.optionals (pythonOlder "3.8") [
    importlib-metadata
  ];

  doInstallCheck = true;

  installCheckPhase = ''
    runHook preInstallCheck

    "$out/bin/patchelf" --version

    runHook postInstallCheck
  '';

  meta = with lib; {
    description = "A small utility to modify the dynamic linker and RPATH of ELF executables.";
    homepage = "https://github.com/mayeut/patchelf-pypi";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
    pythonVersions = [
      "3.7"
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
