# Build recipe for qemu/ruyisdk-ame @ RuyiSDK datestamp 20261016.
#
# Source: https://github.com/ruyisdk/qemu tag AME-Ver0.6, commit
# 6412f1f1cac57f99460cdf689c52c16c62825e0e. The AME extension is
# implemented as experimental Ztt support in the QEMU source tree.
#
# The RuyiSDK datestamp is the HEAD commit time (2026-10-16).
#
# Regenerate the source snapshot with:
#
#     DESTDIR_NAME=qemu-11.1.0-ame-g6412f1f1cac5 \
#     SOURCE_EPOCH=2026-10-16T06:17:26Z \
#     ARTIFACT_NAME=qemu-11.1.0-ame-g6412f1f1cac5.tar.zst \
#     ./scripts/ruyi-package-git-repo \
#         https://github.com/ruyisdk/qemu.git AME-Ver0.6
#
# Upload the result to https://mirror.iscas.ac.cn/ruyisdk/dist/.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://recipes/qemu/_common.star", "qemu_build")

_PV = "11.1.0"
_RUYI_DATESTAMP = "20261016"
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

for name, fn in qemu_build(_CONFIG, source_atom = "source/qemu-ame(==11.1.0-ruyi.20261016)").items():
    RUYI.build.schedule_build(fn, name = name)
