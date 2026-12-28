# QEMU

Recipes for RISC-V QEMU (system and user emulation), one `.star` per
RuyiSDK datestamp (`upstream-*`, `rvp-*`, `ame-*`). Shared logic lives
in `_common.star`.

## Usage

Each recipe resolves its source by atom and lets ruyi core fetch and
verify it from the pinned `packages-index`, so a plain invocation needs
no source argument:

```sh
ruyi admin build-package recipes/qemu/upstream-20250908.star
ruyi admin build-package recipes/qemu/upstream-20250908.star -n linux-riscv64
```

To build an unpublished or locally modified tree, override the source
with a mounted tarball; the override takes precedence over the atom:

```sh
ruyi admin build-package recipes/qemu/upstream-20250908.star \
    -v src=/path/to/qemu-10.0.4.tar.xz
```

Each recipe schedules one build per host: `linux-x86_64`,
`linux-aarch64`, `linux-riscv64`.

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `flavor` | `both` | which emulators to build: `both`, `system`, or `user` |
| `src` | none | local source tarball to mount, overriding the recipe's atom-resolved source |
| `builder_tag` | unified image | container image override |
