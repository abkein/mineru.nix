{
  lib,
  callPackage,
  buildPythonPackage,

  # deps
  numpy,

  # build
  setuptools,
  wheel,
}:

let
  decord-cpp = callPackage ./decord-cpp.nix { };
in
buildPythonPackage (finalAttrs: {
  pname = "decord";
  inherit (decord-cpp) version;
  pyproject = true;

  src = decord-cpp.src;
  sourceRoot = "${finalAttrs.src.name}/python";

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    numpy
  ];

  buildInputs = [
    decord-cpp
  ];

  DECORD_LIBRARY_PATH = "${decord-cpp}/lib";

  pythonImportsCheck = [ "decord" ];

  meta = with lib; {
    description = "Video loader with efficient random access for deep learning";
    longDescription = ''
      `Decord` is a reverse procedure of `Record`. It provides convenient video slicing methods based on a thin wrapper on top of hardware accelerated video decoders, e.g.

      - FFMPEG/LibAV(Done)
      - Nvidia Codecs(Done)
      - Intel Codecs

      `Decord` was designed to handle awkward video shuffling experience in order to provide smooth experiences similar to random image loader for deep learning.

      `Decord` is also able to decode audio from both video and audio files. One can slice video and audio together to get a synchronized result; hence providing a one-stop solution for both video and audio decoding.
    '';
    homepage = "https://github.com/dmlc/decord";
    license = licenses.asl20;
    maintainers = with maintainers; [ abkein ];
    platforms = platforms.linux ++ platforms.darwin;
  };
})
