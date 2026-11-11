# Build recipe for qemu/ruyisdk-ame @ RuyiSDK datestamp 20261027.
#
# Source: https://github.com/ruyisdk/qemu tag AME-Ver0.6, commit
# 6412f1f1cac57f99460cdf689c52c16c62825e0e. The AME extension is
# implemented as experimental Ztt support in the QEMU source tree.
#
# The RuyiSDK datestamp follows the annotated tag date (2026-10-27); the
# tip commit's own committer date is 2026-10-16.
#
# The source tarball is a reproducible snapshot of that tag with submodules:
#
#     git clone --depth 1 --recurse-submodules --shallow-submodules \
#         --branch AME-Ver0.6 https://github.com/ruyisdk/qemu.git \
#         qemu-11.1.0-ame-g6412f1f1cac5
#     find qemu-11.1.0-ame-g6412f1f1cac5 -name .git -prune -exec rm -rf {} +
#     tar --sort=name --format=posix \
#         --pax-option='exthdr.name=%d/PaxHeaders/%f' \
#         --pax-option='delete=atime,delete=ctime' \
#         --clamp-mtime --mtime='2026-10-27T08:41:22Z' \
#         --numeric-owner --owner=0 --group=0 \
#         -cf - qemu-11.1.0-ame-g6412f1f1cac5 | \
#       zstd -19 -T0 -o qemu-11.1.0-ame-g6412f1f1cac5.tar.zst
#
# Upload the result to https://mirror.iscas.ac.cn/ruyisdk/dist/.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/drivers.star", "qemu_invocation")

_PV = "11.1.0"
_RUYI_DATESTAMP = "20261027"
_P = "qemu-11.1.0-ame-g6412f1f1cac5"
_SRCFILE = "%s.tar.zst" % _P

_CONFIG = {
    "build_flavor": "ame",
    "P": _P,
    "PV": _PV,
    "RUYI_DATESTAMP": _RUYI_DATESTAMP,
    "srcfile": _SRCFILE,
    "SRC_URI": "https://mirror.iscas.ac.cn/ruyisdk/dist/%s" % _SRCFILE,
    "pkgversion": "RuyiSDK %s, RuyiSDK-QEMU-v%s-AME-v0.6" % (
        _RUYI_DATESTAMP,
        _PV,
    ),
    "USER_TARGETS": "riscv32-linux-user,riscv64-linux-user",
    "SYSTEM_TARGETS": "riscv32-softmmu,riscv64-softmmu",
}


def _build(ctx):
    arch = ctx.var("arch", default = "x86_64")
    flavor = ctx.var("flavor", default = "both")
    src = ctx.var("src", default = "")
    builder_tag = ctx.var("builder_tag", default = "")

    return qemu_invocation(
        ctx,
        config = _CONFIG,
        arch = arch,
        flavor = flavor,
        src_tarball = src if src else None,
        builder_tag = builder_tag if builder_tag else None,
    )


RUYI.build.schedule_build(_build, name = "qemu-ame-20261027")
