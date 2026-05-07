# Missing dependencies: mineru

Version match: `yes`, `ignored`, `less`, `higher`.

| Name            | Ignore? | Local version | nixpkgs version | required version min | required version max | Version match | Comment                                                                        |
| --------------- | ------- | ------------- | --------------- | -------------------- | -------------------- | ------------- | ------------------------------------------------------------------------------ |
| pdftext         |         | 0.6.3         | missing         | 0.6.3                |                      | yes           | local package satisfies the requirement                                        |
| fast-langdetect | ignore  | 1.0.0         | missing         | 0.2.3                | <0.3.0               | ignored       | local package is present, but its version is above the allowed maximum         |
| mineru-vl-utils |         | 0.2.7         | missing         | 0.2.7                | <1                   | yes           | local package is present, but its version is below the required minimum        |
| qwen-vl-utils   |         | 0.0.14        | missing         | 0.0.14               | <1                   | yes           | local package satisfies the requirement                                        |
| python-pptx     | ignore  |               | 1.0.2           | 1.0.3                | <2                   | ignored       | upstream requires `pypptx-with-oxml`; `mineru.nix` patches it to `python-pptx` |
| vllm            |         | 0.12.0        | 0.16.0          | 0.10.1.1             | <0.12                | higher        | local package is present, but equals the exclusive upper bound                 |
| mlx-vlm         |         |               | 0.4.4           | 0.3.3                | <0.4                 | higher        | no local package found; nixpkgs version is above the allowed maximum           |
| mlx             |         |               | 0.31.2          |                      | <=0.31.1             | higher        | no local package found; nixpkgs version is above the allowed maximum           |
| gradio          |         |               | 6.9.0           | 5.49.1               | <6.9.0               | higher        | no local package found; nixpkgs version is above the allowed maximum           |
