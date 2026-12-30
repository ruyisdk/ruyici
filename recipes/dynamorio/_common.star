# Common backbone for versioned DynamoRIO build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/dynamorio/_common.star", "dynamorio_build")
#
#     data = RUYI.load_toml(
#         "ruyi-build-data://recipes/dynamorio/upstream-20240914.toml")
#     schedule_builds(RUYI, dynamorio_build(data))
#
# ``dynamorio_build`` returns a ``{host: build_function}`` dict from the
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

_HOSTS = ["riscv64"]


def dynamorio_invocation(ctx, config, arch, builder_tag = None):
    """Plan a ``ruyi-build-dynamorio-inner`` run.

    Mirrors the mount set of the legacy ``ruyi-build-dynamorio``
    wrapper: ``out`` and ``work`` (rw), the inner script (ro). Uses
    ``--user root`` per the legacy wrapper (FIXME carried over).
    Configuration that the legacy wrapper hardcoded in the inner
    script is passed as environment variables; ``config`` is a dict
    of those variables and must carry at least:

    ``P``, ``PV``, ``RUYI_DATESTAMP``, ``SRC_URI``, ``SRC_REF``.

    Artifact glob is derived from ``arch``:

    ``dynamorio-riscv-{PV}-ruyi.{RUYI_DATESTAMP}.linux-{arch}.tar.zst``
    """

    if arch not in ("x86_64", "aarch64", "riscv64"):
        fail(
            "dynamorio_invocation: arch must be one of x86_64/aarch64/riscv64 "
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
            fail("dynamorio_invocation: config is missing required key %r" % k)

    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    artifact_glob = "dynamorio-riscv-%s-ruyi.%s.linux-%s.tar.zst" % (
        config["PV"],
        config["RUYI_DATESTAMP"],
        arch,
    )

    return ctx.subprocess(
        argv = docker_run(
            image = image,
            mounts_rw = [
                (repo_host_path(ctx, "out"), "/out"),
                (repo_host_path(ctx, "work"), "/work"),
            ],
            mounts_ro = [
                (
                    ctx.repo_path("recipes/dynamorio/ruyi-build-dynamorio-inner"),
                    "/usr/local/bin/ruyi-build-dynamorio-inner",
                ),
            ],
            env = config,
            extra_docker_args = ["--user", "root"],
            argv = [
                "ruyi-build-dynamorio-inner",
                arch,
            ],
        ),
        cwd = ctx.repo_root,
        produces = [ctx.artifact(glob = artifact_glob)],
    )


def dynamorio_build(data, hosts = None):
    """Return a ``{host: build_function}`` dict for a DynamoRIO build.

    ``data`` is the TOML-dict loaded by the stub.  Expected keys
    match the ``dynamorio_invocation`` required config: ``P``, ``PV``,
    ``RUYI_DATESTAMP``, ``SRC_URI``, ``SRC_REF``.

    ``hosts`` defaults to riscv64-only.
    """
    if hosts == None:
        hosts = list(_HOSTS)

    builds = {}
    for h in hosts:
        def _make_build(_host = h):
            def build(ctx):
                builder_tag = ctx.var("builder_tag", default = "")
                return dynamorio_invocation(
                    ctx,
                    config = data,
                    arch = _host,
                    builder_tag = builder_tag if builder_tag else None,
                )

            return build

        builds[h] = _make_build()

    return builds
