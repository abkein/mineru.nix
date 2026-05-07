# Local packages

If "Ignore?" field says "ignore", then its version mismatch should be marked as ignored in other packages using it.
"local-repo match" — whether local package version matches the current tag in the local clone of upstream repository: `yes`, `no`, `empty`.
"repository checkout tag": the tag the local clone of upstream repository at; `missing` — upstream repository is not cloned locally.

| Name                                  | Ignore? | local-repo match | Local version         | repository checkout tag | nixpkgs version | Comment |
| ------------------------------------- | ------- | ---------------- | --------------------- | ----------------------- | --------------- | ------- |
| decord                                |         | yes              | 0.6.0                 | 0.6.0                   | missing         |         |
| doclayout-yolo                        |         | yes              | 0-unstable-2025-05-07 | 0-unstable-2025-05-07   | missing         |         |
| fast-langdetect                       | ignore  | yes              | 1.0.1                 | 1.0.1                   | missing         |         |
| fasttext-predict                      |         | yes              | 0.9.2.4               | 0.9.2.4                 | missing         |         |
| flash-linear-attention                |         | yes              | 0.5.0                 | 0.5.0                   | missing         |         |
| gradio                                |         |                  | 6.8.0                 | missing                 | 6.9.0           |         |
| lmdeploy                              |         | yes              | 0.12.3                | 0.12.3                  | missing         |         |
| mineru                                |         | yes              | 3.1.8                 | 3.1.8                   | missing         |         |
| mineru-vl-utils                       |         | yes              | 0.2.7                 | 0.2.7                   | missing         |         |
| mistral-common                        |         | yes              | 1.11.2                | 1.11.2                  | 1.8.8           |         |
| mlx                                   |         |                  | 0.31.1                | missing                 | 0.31.2          |         |
| mlx-vlm                               |         |                  | 0.3.9                 | missing                 | 0.4.4           |         |
| mmengine                              |         | yes              | 0.11.0rc2             | 0.11.0rc2               | 0.10.7          |         |
| opentelemetry-semantic-conventions-ai |         |                  | 0.4.1                 | does not exist          | missing         |         |
| pdftext                               |         | yes              | 0.6.3                 | 0.6.3                   | missing         |         |
| qwen-vl-utils                         |         |                  | 0.0.14                | missing                 | missing         |         |
| robust-downloader                     |         | yes              | 0.0.2                 | 0.0.2                   | missing         |         |
| ultralytics-thop                      |         | yes              | 2.0.19                | 2.0.19                  | 2.0.18          |         |
| tilelang                              |         | yes              | 0.1.9                 | 0.1.9                   | missing         |         |
| vllm                                  |         | yes              | 0.11.2                | 0.11.2                  | 0.16.0          |         |
