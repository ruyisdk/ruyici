# LLVM

Recipes for LLVM/Clang toolchains, one `.star` per datestamp
(`upstream-*`, `plct-*`, `ruyisdk-*`). Shared logic lives in
`_common.star`.

## Usage

```sh
ruyi admin build-package recipes/llvm/upstream-20250915.star
ruyi admin build-package recipes/llvm/upstream-20250915.star \
    -v src=/path/to/llvm-project-21.1.1.src.tar.xz -n linux-riscv64
```

Each recipe schedules one build per host: `linux-x86_64`,
`linux-aarch64`, `linux-riscv64`.

Recipes whose source archive is declared in the pinned package index
resolve their source by atom, so no `src` override is needed:

```sh
ruyi admin build-package recipes/llvm/ruyisdk-20261228.star
```

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `src` | none | local source tarball to mount, overriding the recipe's atom-resolved source; if omitted and the recipe declares no atom, the inner script fetches `SRC_URI` |
| `builder_tag` | unified image | container image override |
