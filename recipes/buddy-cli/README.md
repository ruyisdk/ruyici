# buddy-cli

Repack recipes for the upstream RuyiAI Buddy MLIR CLI (`buddy-cli`) release
binaries. Upstream publishes bare ELF assets; the inner script downloads and
verifies them directly (no source package / atom resolution), then repacks
them as the conventional `<name>/bin/buddy-cli` tarballs with executable
permissions. Tarballs are reproducible: member metadata and timestamps are
normalized to the upstream commit time (`SOURCE_EPOCH`).

## Usage

```sh
ruyi admin build-package recipes/buddy-cli/upstream-20261206.star
ruyi admin build-package recipes/buddy-cli/upstream-20261206.star -n riscv64
```

Each recipe schedules one build per host arch: `x86_64`, `riscv64`.

## Build variables (`-v KEY=VALUE`)

| variable | default | meaning |
|----------|---------|---------|
| `builder_tag` | unified image | container image override |
