# Source: https://github.com/ruyisdk/llvm-project/commit/15a6990a121f883ac215df2fc2677c5ace23ec41

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/llvm/_common.star", "llvm_build")

_PV = "22.1.8"
_DATESTAMP = "20260625"
_COMMIT = "15a6990a121f883ac215df2fc2677c5ace23ec41"
_COMMIT_SHORT = _COMMIT[:12]

_CONFIG = {
    "P": "llvm-ruyisdk-%s" % _PV,
    "PV": _PV,
    "RUYI_DATESTAMP": _DATESTAMP,
    "SRC_URI": "https://mirror.iscas.ac.cn/ruyisdk/dist/ruyisdk-llvm-project-%s.src.tar.zst" % _COMMIT,
    "TAR_STRIP_COMPONENTS": "1",
    "LLVM_VENDOR": "RuyiSDK %s RuyiSDK-LLVM-%s (https://github.com/ruyisdk/llvm-project)" % (_DATESTAMP, _COMMIT_SHORT),
    "CLANG_VENDOR": "RuyiSDK",
    "CLANG_REPOSITORY_STRING": "https://github.com/ruyisdk/llvm-project %s RuyiSDK %s" % (_COMMIT, _DATESTAMP),
    "BUG_REPORT_URL": "https://github.com/ruyisdk/llvm-project/issues",
}

schedule_builds(RUYI, llvm_build(_CONFIG, source_atom = "source/llvm-ruyisdk(==22.1.8-ruyi.20260625)"))
