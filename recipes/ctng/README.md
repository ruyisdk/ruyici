# ct-ng toolchains

GNU toolchains built with [crosstool-NG](https://crosstool-ng.github.io/),
with shared logic in `_common.star`. Two kinds of recipe live here:

- The versioned releases `gnu-upstream-*` and `gnu-ruyisdk-*`. Each pairs
  a `.star` stub with a `.toml` (artifact globs, tarball name, datestamp)
  and a `.defconfig.in` seed.
- `adhoc.star`, which builds an arbitrary in-tree defconfig as-is, for
  manual rebuilds or debugging of archival configs (such as those under
  `toolchain-configs/`) that have no versioned recipe.

## Usage

```sh
ruyi admin build-package recipes/ctng/gnu-upstream-0.20260201.0.star
ruyi admin build-package recipes/ctng/gnu-upstream-0.20260201.0.star -n linux-riscv64

ruyi admin build-package recipes/ctng/adhoc.star \
    -v defconfig=toolchain-configs/gnu-plct-xthead/host-amd64.defconfig
```

Scheduled builds (versioned recipes): `linux-x86_64`, `linux-aarch64`,
`linux-riscv64`. Linux hosts build in the unified container on an amd64
box (amd64 natively, the others as Canadian crosses). `adhoc.star`
schedules a single `adhoc` build.

### macOS builds

A `darwin-aarch64` host is defined in each versioned recipe's `.toml`,
but it is **not** scheduled by default. macOS toolchains cannot be
cross-built from another OS — they build natively on an Apple Silicon
rig, directly on the host (no container, via the `-darwin` inner script)
and write to a case-sensitive `build_volume`. Since packagers and CI
nodes are overwhelmingly Linux, the default host set is Linux-only.

To build it, run on macOS and pass an explicit host list that includes
`darwin-aarch64` to `ctng_toolchain` in the recipe stub, e.g.:

```python
hosts = ["darwin-aarch64"]
schedule_builds(RUYI, ctng_toolchain(data, hosts = hosts))
```

Provisioning the macOS rig (case-sensitive volume, a locally built
ct-ng, the GNU userland) is non-trivial; see
[`macos-build-setup.md`](./macos-build-setup.md).


## Build variables (`-v KEY=VALUE`)

| variable | default | applies to | meaning |
|----------|---------|------------|---------|
| `builder_tag` | unified image | all | container image override |
| `ctng_debug` | unset | all | if non-empty and not `0`, enable `CT_DEBUG_CT` and `CT_DEBUG_CT_SAVE_STEPS` |
| `build_volume` | `/Volumes/RuyiSDKBuild` | macOS hosts | case-sensitive build volume path |
| `work_dir` | unset | Linux hosts | absolute existing host directory bind-mounted at `/work` for persistent build state; default is an ephemeral container tmpfs |
| `defconfig` | none | `adhoc.star` (required) | project-relative path to the defconfig to build |
| `glob` | `*.tar.*` | `adhoc.star` | artifact glob used to collect the result tarball |
