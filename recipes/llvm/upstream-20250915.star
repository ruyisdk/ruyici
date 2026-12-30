# Build recipe for llvm/upstream @ datestamp 20250915.
#
# Drives the same ruyi-build-llvm-inner entry point as the legacy
# ./ruyi-build-llvm ./llvm-configs/upstream-20250915.sh workflow.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "21.1.1"
_DATESTAMP = "20250915"
_COMMIT = "5a86dc996c26299de63effc927075dcbfb924167"
_COMMIT_SHORT = _COMMIT[:12]

_CONFIG = {
    "P": "llvm-%s" % _PV,
    "PV": _PV,
    "RUYI_DATESTAMP": _DATESTAMP,
    "SRC_URI": "https://github.com/llvm/llvm-project/releases/download/llvmorg-%s/llvm-project-%s.src.tar.xz" % (_PV, _PV),
    "LLVM_VENDOR": "RuyiSDK %s Upstream-LLVM-%s (https://github.com/llvm/llvm-project)" % (_DATESTAMP, _COMMIT_SHORT),
    "CLANG_VENDOR": "RuyiSDK",
    "CLANG_REPOSITORY_STRING": "https://github.com/llvm/llvm-project %s RuyiSDK %s" % (_COMMIT, _DATESTAMP),
    "BUG_REPORT_URL": "https://github.com/ruyisdk/llvm-project/issues",
}

schedule_builds(RUYI, llvm_build(_CONFIG))
