# Common backbone for versioned wlink build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/wlink/_common.star", "wlink_build")
#
#     data = RUYI.load_toml(
#         "ruyi-build-data://recipes/wlink/upstream-20250524.toml")
#     schedule_builds(RUYI, wlink_build(data))
#
# ``wlink_build`` returns a ``{arch: build_function}`` dict from the
# TOML data.  The stub is responsible for loading the data and scheduling
# the builds -- the backbone is a pure helper with no side effects.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/docker.star", "docker_run")
load("ruyi-build://lib/images.star", "pkgbuilder_image_tag")
load("ruyi-build://lib/paths.star", "repo_host_path")

# Host paths are deliberately assembled from ``ctx.repo_root`` as plain
# strings (via ``repo_host_path``) rather than realpath-resolved through
# ``ctx.repo_path(...)``; this is important for directories such as
# ``work/`` which are commonly symlinked to a tmpfs. Paths that genuinely
# must live inside the project (the inner script) are passed in already
# resolved by the recipe.

_HOSTS = ["aarch64", "riscv64", "x86_64"]


def wlink_invocation(ctx, config, arch, builder_tag = None):
    """Plan a ``ruyi-build-wlink-inner`` run.

    Mirrors the mount set of the legacy ``ruyi-build-wlink`` wrapper:
    ``out`` and ``work`` (rw), the inner script (ro). Uses the
    ``rust-musl`` builder image instead of the ``unified`` one.
    Configuration that the legacy wrapper supplied as command-line
    arguments is passed as environment variables; ``config`` is a
    dict of those variables and must carry at least:

    ``P``, ``PV``, ``RUYI_DATESTAMP``, ``SRC_URI``, ``SRC_REF``.

    ``arch`` must be ``aarch64``, ``riscv64``, or ``x86_64``.

    Artifact glob is derived from ``arch``:

    ``wlink-*.linux-{arch}.tar.gz``
    """

    if arch not in ("aarch64", "riscv64", "x86_64"):
        fail(
            "wlink_invocation: arch must be aarch64, riscv64 or x86_64 "
            + "(got %r)" % arch,
        )

    _required = [
        "P",
        "PV",
        "RUYI_DATESTAMP",
        "SRC_URI",
        "SRC_REF",
    ]
    for k in _required:
        if k not in config:
            fail("wlink_invocation: config is missing required key %r" % k)

    image = builder_tag if builder_tag else pkgbuilder_image_tag("rust-musl", "amd64")

    artifact_glob = "wlink-*.linux-%s.tar.gz" % arch

    return ctx.subprocess(
        argv = docker_run(
            image = image,
            mounts_rw = [
                (repo_host_path(ctx, "out"), "/out"),
                (repo_host_path(ctx, "work"), "/work"),
            ],
            mounts_ro = [
                (
                    ctx.repo_path("recipes/wlink/ruyi-build-wlink-inner"),
                    "/usr/local/bin/ruyi-build-wlink-inner",
                ),
            ],
            env = config,
            argv = [
                "ruyi-build-wlink-inner",
                arch,
            ],
        ),
        cwd = ctx.repo_root,
        produces = [ctx.artifact(glob = artifact_glob)],
    )


def wlink_build(data, hosts = None):
    """Return a ``{arch: build_function}`` dict for a wlink build.

    ``data`` is the TOML-dict loaded by the stub.  Expected keys
    match the ``wlink_invocation`` required config: ``P``, ``PV``,
    ``RUYI_DATESTAMP``, ``SRC_URI``, ``SRC_REF``.

    ``hosts`` defaults to aarch64, riscv64 and x86_64.
    """
    if hosts == None:
        hosts = list(_HOSTS)

    builds = {}
    for h in hosts:
        def _make_build(_host = h):
            def build(ctx):
                builder_tag = ctx.var("builder_tag", default = "")
                return wlink_invocation(
                    ctx,
                    config = data,
                    arch = _host,
                    builder_tag = builder_tag if builder_tag else None,
                )

            return build

        builds[h] = _make_build()

    return builds
