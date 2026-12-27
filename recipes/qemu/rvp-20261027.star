# Build recipe for qemu/ruyisdk-rvp @ RuyiSDK datestamp 20261027.
#
# Source: https://github.com/ruyisdk/qemu tag P-Ver0.6, commit
# f89c735013913a6ff30372151a7b04d3833208ed.
#
# The RuyiSDK datestamp is the HEAD commit time (2026-10-27).
#
# Regenerate the source snapshot with:
#
#     DESTDIR_NAME=qemu-11.1.0-rvp-gf89c73501391 \
#     SOURCE_EPOCH=2026-10-27T07:32:45Z \
#     ARTIFACT_NAME=qemu-11.1.0-rvp-gf89c73501391.tar.zst \
#     ./scripts/ruyi-package-git-repo \
#         https://github.com/ruyisdk/qemu.git P-Ver0.6
#
# Upload the result to https://mirror.iscas.ac.cn/ruyisdk/dist/.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://recipes/qemu/_common.star", "qemu_build")

_PV = "11.1.0"
_RUYI_DATESTAMP = "20261027"
_P = "qemu-11.1.0-rvp-gf89c73501391"
_SRCFILE = "%s.tar.zst" % _P

_CONFIG = {
    "build_flavor": "rvp",
    "P": _P,
    "PV": _PV,
    "RUYI_DATESTAMP": _RUYI_DATESTAMP,
    "srcfile": _SRCFILE,
    "SRC_URI": "https://mirror.iscas.ac.cn/ruyisdk/dist/%s" % _SRCFILE,
    "pkgversion": "RuyiSDK %s, RuyiSDK-QEMU-v%s-RVP-v0.6" % (
        _RUYI_DATESTAMP,
        _PV,
    ),
    "USER_TARGETS": "riscv32-linux-user,riscv64-linux-user",
    "SYSTEM_TARGETS": "riscv32-softmmu,riscv64-softmmu",
}

for name, fn in qemu_build(_CONFIG, source_atom = "source/qemu-rvp(==11.1.0-ruyi.20261027)").items():
    RUYI.build.schedule_build(fn, name = name)
