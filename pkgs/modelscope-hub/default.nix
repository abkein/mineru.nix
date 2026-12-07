{
  fetchFromGitHub,
  modelscope-hub,
  cryptography,
  huggingface-hub,
  requests,
  urllib3,
}:
modelscope-hub.overridePythonAttrs (
  finalAttrs: old: {
    version = "0.7.3";
    src = fetchFromGitHub {
      owner = "modelscope";
      repo = "modelscope_hub";
      tag = "v${finalAttrs.version}";
      hash = "sha256-RoBhafjj3ohpt2qtptYUBd+qxzKpH8RheBroE0/vhBo=";
    };
    disabledTestPaths = [ ];
    nativeCheckInputs = old.nativeCheckInputs ++ [ huggingface-hub ];
    preCheck = ''
      # Let child interpreters see the installed package and its Nix dependencies.
      substituteInPlace tests/test_upload_config.py \
        --replace-fail 'child_env["PYTHONPATH"] = _SRC' '# inherit PYTHONPATH'
    '';
    dependencies = old.dependencies ++ [
      cryptography
      requests
      urllib3
    ];
  }
)
