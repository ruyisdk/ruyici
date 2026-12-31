# Build recipe for llvm/plct @ datestamp 20240511.
#
# Drives the same ruyi-build-llvm-inner entry point as the legacy
# ./ruyi-build-llvm ./llvm-configs/plct-20240511.sh workflow.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "17.0.6"
_CONFIG = {
    "P": "llvm-plct-%s" % _PV,
    "PV": _PV,
    "RUYI_DATESTAMP": "20240511",
    "SRC_URI": "https://mirror.iscas.ac.cn/ruyisdk/dist/ruyisdk-llvm-project-544dd2983c6289abfdf72d5372f30d3ae5bf4cb9.src.tar.zst",
    "TAR_STRIP_COMPONENTS": "2",
}

schedule_builds(RUYI, llvm_build(_CONFIG, source_atom = "source/llvm-plct(==17.0.6-ruyi.20240511)"))
