# CI scripts of RuyiSDK

![GitHub License](https://img.shields.io/github/license/ruyisdk/ruyici)

For now, a collection of scripts used to produce official RuyiSDK builds for
various packages. Eventually this will become the "source package repository"
of the official RuyiSDK software repository.

## Building packages

Builds are driven by recipes under [`recipes/`](./recipes/), one
subdirectory per package. Each recipe is a small Starlark file that
declares one or more scheduled builds, run with `ruyi admin
build-package`:

```sh
ruyi admin build-package recipes/qemu/upstream-20250908.star \
    -v src=/path/to/qemu-10.0.4.tar.xz
```

Flags:

- `--dry-run` prints the rendered `docker run` argv without executing
  anything.
- `-n <name>` runs only the named scheduled build (e.g. `-n riscv64`).
- `-v KEY=VALUE` sets a build variable (repeatable).

Each package documents its recipes, scheduled build names and variables
in its own `recipes/<package>/README.md`.

## Contributing

We welcome contributions to RuyiSDK! Please see our [contribution guidelines](./CONTRIBUTING.md) ([中文](./CONTRIBUTING.zh.md)) for details on how to get started.

## License

Copyright &copy; Institute of Software, Chinese Academy of Sciences (ISCAS).
All rights reserved.

The code content of this repository is licensed under the [Apache 2.0 license](./LICENSE-Apache.txt).

All trademarks referenced herein are property of their respective holders.
