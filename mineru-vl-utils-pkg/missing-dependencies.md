# Missing dependencies: mineru-vl-utils

"Local version": `x.y.z`, `missing`.
"nixpkgs version": `x.y.z`, `missing`.
"Version match" — requirements against any(local, nixpkgs): `yes`, `ignored`, `less`, `higher`, empty.
"required version min": `x.y.z`, empty.
"required version max": `x.y.z`, empty.
"Local conflict" — whether local version conflicts with required version (min/max): `yes`, `no`.

| Name    | Ignore? | Local version | nixpkgs version | required version min | required version max | Version match | Local conflict | Comment |
| ------- | ------- | ------------- | --------------- | -------------------- | -------------------- | ------------- | -------------- | ------- |
| vllm    |         | 0.11.2        | 0.16.0          | >=0.10.1.1           | <0.12                | higher        | no             |         |
| mlx-vlm |         | 0.3.9         | 0.4.4           | >=0.3.3              | <0.4.0               | higher        | no             |         |
| mlx     |         | 0.31.1        | 0.31.2          |                      | <=0.31.1             | higher        | no             |         |
