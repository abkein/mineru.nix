# Missing dependencies: mineru

| Name | nixpkgs version | required version min | required version max | resolution status |
|------|-----------------|----------------------|----------------------|-------------------|
| pdftext | missing | 0.6.3 | | not present in `python313Packages` |
| fast-langdetect | missing | 0.2.3 | <0.3.0 | not present in `python313Packages` |
| mineru-vl-utils | missing | 0.2.7 | <1 | not present in `python313Packages` |
| qwen-vl-utils | missing | 0.0.14 | <1 | not present in `python313Packages` |
| python-pptx | 1.0.2 | 1.0.3 | <2 | upstream requires `pypptx-with-oxml`; `mineru.nix` patches it to `python-pptx` |
| vllm | 0.16.0 | 0.10.1.1 | <0.12 | nixpkgs version is above the allowed maximum |
| mlx-vlm | 0.4.4 | 0.3.3 | <0.4 | nixpkgs version is above the allowed maximum |
| mlx | 0.31.2 | | <=0.31.1 | nixpkgs version is above the allowed maximum |
| gradio | 6.9.0 | 5.49.1 | <6.9.0 | nixpkgs version is above the allowed maximum; upstream also excludes 6.0.0 through 6.7.0 |
