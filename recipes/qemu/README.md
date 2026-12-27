# QEMU

Recipes for RISC-V QEMU (system and user emulation), one `.star` per
RuyiSDK datestamp (`upstream-*`, `rvp-*`, `ame-*`). Shared logic lives
in `_common.star`.

## Usage

```sh
ruyi admin build-package recipes/qemu/upstream-20250908.star \
    -v src=/path/to/qemu-10.0.4.tar.xz
```

Each recipe schedules one build, named `qemu-<flavor>-<datestamp>`.

The `upstream-20260421.star` recipe (QEMU 11.0.0) instead declares its
source by atom and lets ruyi core fetch it from the pinned
`packages-index`, so no `src` override is needed:

```sh
ruyi admin build-package recipes/qemu/upstream-20260421.star
```

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `arch` | `x86_64` | host arch of the build (`x86_64`/`aarch64`/`riscv64`) |
| `flavor` | `both` | which emulators to build: `both`, `system`, or `user` |
| `src` | none | local source tarball to mount; if omitted the inner script fetches `SRC_URI`. Ignored by recipes that resolve their source by atom. |
| `builder_tag` | unified image | container image override |
