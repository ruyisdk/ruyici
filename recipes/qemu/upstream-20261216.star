# Build recipe for qemu/upstream @ RuyiSDK datestamp 20261216 (QEMU 11.2.0).

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/qemu/_common.star", "qemu_build")

_PV = "11.2.0"
_RUYI_DATESTAMP = "20261216"
_P = "qemu-%s" % _PV
_SRCFILE = "%s.tar.xz" % _P

_CONFIG = {
    "build_flavor": "upstream",
    "P": _P,
    "PV": _PV,
    "RUYI_DATESTAMP": _RUYI_DATESTAMP,
    "srcfile": _SRCFILE,
    "pkgversion": "RuyiSDK %s, Upstream-QEMU-v%s" % (_RUYI_DATESTAMP, _PV),
    "USER_TARGETS": "riscv32-linux-user,riscv64-linux-user",
    "SYSTEM_TARGETS": "riscv32-softmmu,riscv64-softmmu",
}

schedule_builds(RUYI, qemu_build(_CONFIG, source_atom = "source/qemu(==%s)" % (_PV, )))
