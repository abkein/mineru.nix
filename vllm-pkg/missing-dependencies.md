# Missing dependencies: vllm

"Local version": `x.y.z`, `missing`.
"nixpkgs version": `x.y.z`, `missing`.
"Version match" — requirements against any(local, nixpkgs): `yes`, `ignored`, `less`, `higher`, empty.
"required version min": `x.y.z`, empty.
"required version max": `x.y.z`, empty.
"Local conflict" — whether local version conflicts with required version (min/max): `yes`, `no`.

| Name               | Ignore? | Local version | nixpkgs version | required version min | required version max | Version match | Local conflict | Comment                                                                                                    |
| ------------------ | ------- | ------------- | --------------- | -------------------- | -------------------- | ------------- | -------------- | ---------------------------------------------------------------------------------------------------------- |
| anthropic          |         | 0.71.0        | 0.94.0          | 0.71.0               | <=0.71.0             | yes           | no             | copied from nixpkgs commit `58f8ad8b06bf`                                                                  |
| cmake              | ignore  | missing       | 4.1.2           | 3.26.1               | <4                   | ignored       | no             | upper bound only appears in ROCm build requirements                                                        |
| compressed-tensors | ignore  | missing       | 0.15.0.1        | 0.12.2               | <=0.12.2             | ignored       | no             | local nixpkgs history skips the required `0.12.2` release                                                  |
| flashinfer         | ignore  | missing       | 0.6.4           | 0.5.2                | <=0.5.2              | ignored       | no             | local nixpkgs history skips the required `0.5.2` release                                                   |
| llguidance         |         | 1.3.0         | 1.7.4           | 1.3.0                | <1.4.0               | yes           | no             | copied from nixpkgs commit `368da01dbf62`                                                                  |
| numba              | ignore  | missing       | 0.63.1          | 0.61.2               | <=0.61.2             | ignored       | no             | required historical expression needs `llvmlite` 0.44.0 with removed LLVM 15                                |
| oneDNN             |         | 3.10          | 3.11.2          | 3.10                 | <=3.10               | yes           | no             | copied from nixpkgs commit `bf559bd45a91`                                                                  |
| setuptools         | ignore  | missing       | 80.10.1         | 77.0.3               | <80.0.0              | ignored       | no             | stricter upper bound only appears in ROCm requirements; `vllm.nix` already relaxes build-system setuptools |
| torch              | ignore  | missing       | 2.11.0          | 2.8.0                | <=2.9.0              | ignored       | no             | upstream has target-specific exact pins; `vllm.nix` already relaxes Torch metadata                         |
| torchaudio         | ignore  | missing       | 2.11.0          | 2.9.0                | <=2.9.0              | ignored       | no             | CUDA/ROCm exact pin; CPU x86_64 is unpinned                                                                |
| torchvision        | ignore  | missing       | 0.26.0          | 0.24.0               | <=0.24.0             | ignored       | no             | CUDA/ROCm exact pin; CPU x86_64 is unpinned                                                                |
| xformers           | ignore  | missing       | 0.0.35          | 0.0.33.post1         | <=0.0.33.post1       | ignored       | no             | local nixpkgs history skips the required `0.0.33.post1` release                                            |
| xgrammar           | ignore  | missing       | 0.1.33          | 0.1.25               | <=0.1.25             | ignored       | no             | local nixpkgs history skips the required `0.1.25` release                                                  |
