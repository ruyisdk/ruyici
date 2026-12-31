RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "23.1.8"
_DATESTAMP = "20261215"
_COMMIT = "8bd1f7f0e77138b8a5a310dd1d74e74510aa32a3"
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

schedule_builds(RUYI, llvm_build(_CONFIG, source_atom = "source/llvm(==23.1.8)"))
