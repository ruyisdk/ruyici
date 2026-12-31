# Ad-hoc ct-ng build recipe for defconfigs without a dedicated recipe.
#
# This replaces the retired ``legacy/ruyi-build-ctng`` wrapper. It builds
# a single ct-ng defconfig as-is, for manual rebuilds or debugging of the
# archival/experimental configs under ``toolchain-configs/`` (and any
# other defconfig living inside the project tree) that do not warrant a
# versioned recipe of their own.
#
# Usage:
#
#     ruyi admin build-package recipes/ctng/adhoc.star \
#         -v defconfig=toolchain-configs/gnu-plct-xthead/host-amd64.defconfig
#
# User vars:
#
#   * ``defconfig`` (required) — project-relative path to the defconfig
#     to build. It is passed to ct-ng verbatim; no seed rendering (host
#     triplet, tarball renaming) is applied.
#   * ``glob`` (optional, default ``*.tar.*``) — artifact glob used to
#     collect the result tarball.
#   * ``builder_tag`` (optional) — container image override.
#   * ``work_dir`` (optional) — absolute host directory bind-mounted at
#     ``/work`` for persistent build state; must already exist. Defaults to
#     an ephemeral container tmpfs.
#   * ``ctng_debug`` (optional) — if set to a non-empty value other than
#     ``"0"``, enable ``CT_DEBUG_CT`` and ``CT_DEBUG_CT_SAVE_STEPS``.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://recipes/ctng/_common.star", "ctng_invocation")


def _build(ctx):
    defconfig = ctx.var("defconfig", default = "")
    if not defconfig:
        fail("adhoc: -v defconfig=<project-relative path> is required")

    builder_tag = ctx.var("builder_tag", default = "")
    return ctng_invocation(
        ctx,
        defconfig_path = ctx.repo_path(defconfig),
        artifact_globs = [ctx.var("glob", default = "*.tar.*")],
        builder_tag = builder_tag if builder_tag else None,
        work_dir = ctx.var("work_dir", default = ""),
        debug = ctx.var("ctng_debug", default = "") not in ("", "0"),
    )


RUYI.build.schedule_build(_build, name = "adhoc")
