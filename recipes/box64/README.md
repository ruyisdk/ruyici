# box64

Recipes for the [box64](https://github.com/ptitSeb/box64) x86_64
userspace emulator, one `.star`+`.toml` pair per datestamp (`upstream-*`,
`upstream-git-*`). Shared logic lives in `_common.star`. box64 emulates
x86_64, so only non-x86_64 hosts are built.

## Usage

```sh
ruyi admin build-package recipes/box64/upstream-20260421.star
ruyi admin build-package recipes/box64/upstream-20260421.star -n riscv64
```

Each recipe schedules one build per host arch: `aarch64`, `riscv64`.

Recipes whose source archive is declared in the pinned package index
resolve their source by atom, so no `src` override is needed:

```sh
ruyi admin build-package recipes/box64/upstream-git-20240702.star
```

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `src` | none | local source tarball to mount, overriding the recipe's atom-resolved source; if omitted and the recipe declares no atom, the inner script fetches `SRC_URI` |
| `builder_tag` | unified image | container image override |
