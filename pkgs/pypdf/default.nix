{ pypdf }:

# DocVortex's vector pagination relies on the stream positions from pypdf < 7.3.
pypdf.overridePythonAttrs (
  finalAttrs: old: {
    version = "7.2.0";
    src = old.src.override {
      tag = finalAttrs.version;
      hash = "sha256-chgdoLSpE2m7HXaX9Z3wkvZd639vgK7QA4PEQBnkyhM=";
    };
  }
)
