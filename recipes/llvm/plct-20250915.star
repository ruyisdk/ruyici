# Build recipe for llvm/plct @ datestamp 20250915.
#
# Drives the same ruyi-build-llvm-inner entry point as the legacy
# ./ruyi-build-llvm ./llvm-configs/plct-20250915.sh workflow.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "21.1.0"
_DATESTAMP = "20250915"
_COMMIT = "3623fe661ae35c6c80ac221f14d85be76aa870f"
_COMMIT_SHORT = _COMMIT[:12]

_CONFIG = {
    "P": "llvm-plct-%s" % _PV,
    "PV": _PV,
    "RUYI_DATESTAMP": _DATESTAMP,
    "SRC_URI": "https://mirror.iscas.ac.cn/ruyisdk/dist/ruyisdk-llvm-project-%s.src.tar.zst" % _COMMIT,
    "TAR_STRIP_COMPONENTS": "2",
    "LLVM_VENDOR": "RuyiSDK %s RuyiSDK-LLVM-%s (https://github.com/ruyisdk/llvm-project)" % (_DATESTAMP, _COMMIT_SHORT),
    "CLANG_VENDOR": "RuyiSDK",
    "CLANG_REPOSITORY_STRING": "https://github.com/ruyisdk/llvm-project %s RuyiSDK %s" % (_COMMIT, _DATESTAMP),
    "BUG_REPORT_URL": "https://github.com/ruyisdk/llvm-project/issues",
}

schedule_builds(RUYI, llvm_build(_CONFIG, source_atom = "source/llvm-plct(==21.1.0-ruyi.20250915)"))
