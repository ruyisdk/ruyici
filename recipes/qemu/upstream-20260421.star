# Build recipe for qemu/upstream @ RuyiSDK datestamp 20260421 (QEMU 11.0.0).

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://recipes/qemu/_common.star", "qemu_build")

_PV = "11.0.0"
_RUYI_DATESTAMP = "20260421"
_P = "qemu-%s" % _PV
_SRCFILE = "%s.tar.xz" % _P

_CONFIG = {
    "build_flavor": "upstream",
    "P": _P,
    "PV": _PV,
    "RUYI_DATESTAMP": _RUYI_DATESTAMP,
    "srcfile": _SRCFILE,
    "SRC_URI": "https://download.qemu.org/%s" % _SRCFILE,
    "pkgversion": "RuyiSDK %s, Upstream-QEMU-v%s" % (_RUYI_DATESTAMP, _PV),
    "USER_TARGETS": "riscv32-linux-user,riscv64-linux-user",
    "SYSTEM_TARGETS": "riscv32-softmmu,riscv64-softmmu",
}

for name, fn in qemu_build(_CONFIG, source_atom = "source/qemu(==11.0.0)").items():
    RUYI.build.schedule_build(fn, name = name)
