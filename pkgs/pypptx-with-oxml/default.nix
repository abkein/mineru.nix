{ fetchPypi, python-pptx }:
python-pptx.overridePythonAttrs (
  finalAttrs: old: {
    pname = "pypptx-with-oxml";
    version = "1.0.3";
    src = fetchPypi {
      pname = "pypptx_with_oxml";
      inherit (finalAttrs) version;
      hash = "sha256-oJPYyOmd/NATHqmLTbwKCkCt9Ehp7bt0xX0MuHuOQgg=";
    };
    meta = old.meta // {
      description = "Python PowerPoint library with extended Office XML support";
      homepage = "https://github.com/Sidney233/python-pptx";
    };
  }
)
