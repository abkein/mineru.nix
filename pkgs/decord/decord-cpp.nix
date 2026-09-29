{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  ffmpeg_4,
  cudaPackages,
  enableCUDA ? false,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "decord-cpp";
  version = "0.6.0";

  src = fetchFromGitHub {
    owner = "dmlc";
    repo = "decord";
    rev = "v${finalAttrs.version}";
    sha256 = "sha256-GeNOvtn1yBQRx8D5zl4fa1PoKBzvhlrxx92uUMdbCfI=";
    fetchSubmodules = true;
  };

  patches = [
    ./0001-add-missing-cstdint-include.patch
  ];

  nativeBuildInputs = [
    cmake
    pkg-config
  ]
  ++ lib.optionals enableCUDA [
    cudaPackages.cuda_nvcc
    cudaPackages.cuda_cudart
  ];

  buildInputs = [
    ffmpeg_4
  ]
  ++ lib.optionals enableCUDA [ cudaPackages.libcufft ];

  cmakeFlags = [
    (lib.cmakeBool "USE_CUDA" enableCUDA)
  ];

  meta = with lib; {
    description = "C++ library for video decoding with efficient random access";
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
    platforms = platforms.linux ++ platforms.darwin;
    maintainers = with lib.maintainers; [ abkein ];
  };
})
