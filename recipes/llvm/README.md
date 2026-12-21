# LLVM

Recipes for LLVM/Clang toolchains, one `.star` per datestamp
(`upstream-*`, `plct-*`, `ruyisdk-*`). Shared logic lives in
`_common.star`.

## Usage

```sh
ruyi admin build-package recipes/llvm/upstream-20250915.star
ruyi admin build-package recipes/llvm/upstream-20250915.star \
    -v src=/path/to/llvm-project-21.1.1.src.tar.xz -n riscv64
```

Each recipe schedules one build per host arch: `x86_64`, `aarch64`,
`riscv64`.

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `src` | none | local source tarball to mount; if omitted the inner script fetches `SRC_URI` |
| `builder_tag` | unified image | container image override |
