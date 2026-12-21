# wlink

Recipes for the [wlink](https://github.com/ch32-rs/wlink) WCH-Link debug
probe tool, one `.star`+`.toml` pair per datestamp (`upstream-*`). Shared
logic lives in `_common.star`. These build in the `rust-musl` container
image rather than the `unified` one.

## Usage

```sh
ruyi admin build-package recipes/wlink/upstream-20260501.star
ruyi admin build-package recipes/wlink/upstream-20260501.star -n riscv64
```

Each recipe schedules one build per host arch: `aarch64`, `riscv64`,
`x86_64`.

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `builder_tag` | rust-musl image | container image override |
