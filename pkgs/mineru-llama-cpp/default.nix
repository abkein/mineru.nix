{
  lib,
  stdenv,
  buildPythonPackage,
  fetchPypi,
  autoPatchelfHook,
  vulkan-loader,
  python,
}:
let
  wheels = {
    x86_64-linux = {
      platform = "manylinux_2_28_x86_64";
      hash = "sha256-ukRvIRSByjPEIJA1iouTNx6p/tWcHUZogpWPolimZDY=";
    };
    aarch64-linux = {
      platform = "manylinux_2_28_aarch64";
      hash = "sha256-nrsr+UkuWqVqBVOmOmiCbxm+hTi2/6XE7GKxpx4expA=";
    };
    aarch64-darwin = {
      platform = "macosx_14_0_arm64";
      hash = "sha256-aTWGocHB92F/QvWVZhbqMyKOzBbnL6g9euBmu0ke+CE=";
    };
  };
in
buildPythonPackage (finalAttrs: {
  pname = "mineru-llama-cpp";
  # MinerU 4.3.0 probes the ggml 0.x SONAME provided by this release.
  version = "0.2.1";
  format = "wheel";

  # Includes upstream's patched llama-server and its matching ggml modules.
  src = fetchPypi {
    pname = "mineru_llama_cpp";
    inherit (finalAttrs) version;
    format = "wheel";
    dist = "cp311";
    python = "cp311";
    abi = "abi3";
    inherit (wheels.${stdenv.hostPlatform.system}) platform hash;
  };

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    stdenv.cc.cc.lib
    vulkan-loader
  ];

  pythonImportsCheck = [ "mineru_llama_cpp._mineru_llama_cpp" ];
  postInstallCheck = ''
    "$out/${python.sitePackages}/mineru_llama_cpp/bin/llama-server" --version
  '';

  meta = {
    description = "In-process llama.cpp inference engine for MinerU";
    homepage = "https://github.com/opendatalab/mineru-llama-cpp";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.abkein ];
    platforms = builtins.attrNames wheels;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
