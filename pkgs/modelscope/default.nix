{
  lib,
  fetchPypi,
  modelscope,
  urllib3,
}:
modelscope.overridePythonAttrs (
  finalAttrs: old: {
    version = "1.40.3";
    src = fetchPypi {
      inherit (finalAttrs) pname version;
      hash = "sha256-0GWaZw8xTO2cXI08E4A9w3BbOBpA7Rw6DEWhbDFYDsY=";
    };
    dependencies = old.dependencies ++ [ urllib3 ];
    # CVE-2026-84202 affects releases through 1.40.0.
    meta = old.meta // {
      knownVulnerabilities = builtins.filter (advisory: !(lib.hasPrefix "CVE-2026-84202:" advisory)) (
        old.meta.knownVulnerabilities or [ ]
      );
    };
  }
)
