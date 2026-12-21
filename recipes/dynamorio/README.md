# DynamoRIO

Recipes for the [DynamoRIO](https://dynamorio.org/) dynamic
instrumentation engine, one `.star`+`.toml` pair per datestamp
(`upstream-*`). Shared logic lives in `_common.star`.

## Usage

```sh
ruyi admin build-package recipes/dynamorio/upstream-20260627.star
```

Each recipe schedules a single `riscv64` build.

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `builder_tag` | unified image | container image override |
