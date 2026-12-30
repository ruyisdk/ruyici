# Build recipe for llvm/upstream @ datestamp 20231121.
#
# Drives the same ruyi-build-llvm-inner entry point as the legacy
# ./ruyi-build-llvm ./llvm-configs/upstream-20231121.sh workflow.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "17.0.5"
_CONFIG = {
    "P": "llvm-%s" % _PV,
    "PV": _PV,
    "RUYI_DATESTAMP": "20231121",
    "SRC_URI": "https://github.com/llvm/llvm-project/releases/download/llvmorg-%s/llvm-project-%s.src.tar.xz" % (_PV, _PV),
}

schedule_builds(RUYI, llvm_build(_CONFIG))
