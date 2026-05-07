# Missing dependencies: mineru

"Local version": `x.y.z`, `missing`.
"nixpkgs version": `x.y.z`, `missing`.
"Version match" — requirements against any(local, nixpkgs): `yes`, `ignored`, `less`, `higher`, empty.
"required version min": `x.y.z`, empty.
"required version max": `x.y.z`, empty.
"Local conflict" — whether local version conflicts with required version (min/max): `yes`, `no`.

| Name            | Ignore? | Local version | nixpkgs version | required version min | required version max | Version match | Local conflict | Comment                                                                        |
| --------------- | ------- | ------------- | --------------- | -------------------- | -------------------- | ------------- | -------------- | ------------------------------------------------------------------------------ |
| pdftext         |         | 0.6.3         | missing         | 0.6.3                |                      | yes           | no             | local package satisfies the requirement                                        |
| fast-langdetect | ignore  | 1.0.0         | missing         | 0.2.3                | <0.3.0               | ignored       | no             | local package is present, but its version is above the allowed maximum         |
| mineru-vl-utils |         | 0.2.7         | missing         | 0.2.7                | <1                   | yes           | no             | local package satisfies the requirement                                        |
| qwen-vl-utils   |         | 0.0.14        | missing         | 0.0.14               | <1                   | yes           | no             | local package satisfies the requirement                                        |
| python-pptx     | ignore  | missing       | 1.0.2           | 1.0.3                | <2                   | ignored       | no             | upstream requires `pypptx-with-oxml`; `mineru.nix` patches it to `python-pptx` |
| vllm            |         | 0.11.2        | 0.16.0          | 0.10.1.1             | <0.12                | yes           | no             | copied from nixpkgs commit `46fb62a89aaa`                                      |
| mlx-vlm         |         | 0.3.9         | 0.4.4           | 0.3.3                | <0.4                 | yes           | no             | copied from nixpkgs commit `57b0d543a25d`                                      |
| mlx             |         | 0.31.1        | 0.31.2          |                      | <=0.31.1             | yes           | no             | copied from nixpkgs commit `e195735749ce`                                      |
| gradio          |         | 6.8.0         | 6.9.0           | 5.49.1               | <6.9.0               | yes           | no             | copied from nixpkgs commit `2236517ed2c4`; includes `gradio-client` 2.0.1      |
