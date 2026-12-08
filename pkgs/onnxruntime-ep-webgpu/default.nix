{
  lib,
  stdenv,
  buildPythonPackage,
  fetchPypi,
  python,
  autoPatchelfHook,
  vulkan-loader,
}:
let
  hashes = {
    x86_64-linux = "sha256-XYyWHtqRqIlhytH7diHzifAGsYSX1uqez5b3KfBmy/s=";
    aarch64-linux = "sha256-F/Zg21OxpQnGPnIaxnhKLaocTpGpaFI+6ZhlBe5bClU=";
  };
in
buildPythonPackage (finalAttrs: {
  pname = "onnxruntime-ep-webgpu";
  version = "0.4.0";
  format = "wheel";
  src = fetchPypi {
    pname = "onnxruntime_ep_webgpu";
    inherit (finalAttrs) version;
    format = "wheel";
    dist = "py3";
    python = "py3";
    platform = "manylinux_2_28_${stdenv.hostPlatform.parsed.cpu.name}";
    hash = hashes.${stdenv.hostPlatform.system};
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  # Dawn dlopens Vulkan from the provider .so in a fresh calibration worker.
  appendRunpaths = [ (lib.makeLibraryPath [ vulkan-loader ]) ];
  pythonImportsCheck = [ "onnxruntime_ep_webgpu" ];
  postInstallCheck = ''
    provider="$out/${python.sitePackages}/onnxruntime_ep_webgpu/libonnxruntime_providers_webgpu.so"
    patchelf --print-rpath "$provider" | tr ':' '\n' | grep -Fx '${lib.getLib vulkan-loader}/lib'
  '';

  meta = {
    description = "WebGPU execution provider plugin for ONNX Runtime";
    homepage = "https://onnxruntime.ai/";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.abkein ];
    platforms = builtins.attrNames hashes;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
