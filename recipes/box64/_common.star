# Common backbone for versioned box64 build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/box64/_common.star", "box64_build")
#
#     data = RUYI.load_toml(
#         "ruyi-build-data://recipes/box64/upstream-20240718.toml")
#     schedule_builds(RUYI, box64_build(data))
#
# ``box64_build`` returns a ``{host: build_function}`` dict from the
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

_HOSTS = ["aarch64", "riscv64"]


def box64_invocation(ctx, config, arch, src_tarball = None, builder_tag = None):
    """Plan a ``ruyi-build-box64-inner`` run.

    Mirrors the mount set of the legacy ``ruyi-build-box64`` wrapper:
    ``out`` and ``work`` (rw), the inner script and the optional source
    tarball (ro), and ``/tmp/mem`` as a real tmpfs.  Configuration that
    the legacy wrapper read from a sourced shell file is passed as
    environment variables instead; ``config`` is a dict of those
    variables and must carry at least:

    ``P``, ``PV``, ``RUYI_DATESTAMP``, ``SRC_URI``.

    Additional optional keys such as ``TAR_STRIP_COMPONENTS`` and
    ``USE_MEM`` may also be included and are passed through verbatim.

    ``arch`` must be ``aarch64`` or ``riscv64`` (x86_64 is explicitly
    rejected -- box64 emulates x86_64, so building for the native host
    is useless).

    Artifact glob is derived from ``arch``:

    ``{P}.linux-{arch}.tar.zst``
    """

    if arch not in ("aarch64", "riscv64"):
        fail(
            "box64_invocation: arch must be aarch64 or riscv64 "
            + "(got %r)" % arch,
        )

    _required = [
        "P",
        "PV",
        "RUYI_DATESTAMP",
        "SRC_URI",
    ]
    for k in _required:
        if k not in config:
            fail("box64_invocation: config is missing required key %r" % k)

    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    mounts_ro = [
        (
            ctx.repo_path("recipes/box64/ruyi-build-box64-inner"),
            "/usr/local/bin/ruyi-build-box64-inner",
        ),
    ]
    if src_tarball:
        mounts_ro.append((src_tarball, "/tmp/src.tar.xz"))

    artifact_glob = "%s.linux-%s.tar.zst" % (config["P"], arch)

    return ctx.subprocess(
        argv = docker_run(
            image = image,
            mounts_rw = [
                (repo_host_path(ctx, "out"), "/out"),
                (repo_host_path(ctx, "work"), "/work"),
            ],
            mounts_ro = mounts_ro,
            tmpfs = ["/tmp/mem"],
            env = config,
            argv = [
                "ruyi-build-box64-inner",
                arch,
            ],
        ),
        cwd = ctx.repo_root,
        produces = [ctx.artifact(glob = artifact_glob)],
    )


def box64_build(data, hosts = None):
    """Return a ``{host: build_function}`` dict for a box64 build.

    ``data`` is the TOML-dict loaded by the stub.  Expected keys
    match the ``box64_invocation`` required config: ``P``, ``PV``,
    ``RUYI_DATESTAMP``, ``SRC_URI``.  ``TAR_STRIP_COMPONENTS`` and
    ``USE_MEM`` are optional.

    ``hosts`` defaults to aarch64 and riscv64 (x86_64 is rejected).
    """
    if hosts == None:
        hosts = list(_HOSTS)

    builds = {}
    for h in hosts:
        def _make_build(_host = h):
            def build(ctx):
                builder_tag = ctx.var("builder_tag", default = "")
                src_tarball = ctx.var("src", default = "")
                return box64_invocation(
                    ctx,
                    config = data,
                    arch = _host,
                    src_tarball = src_tarball if src_tarball else None,
                    builder_tag = builder_tag if builder_tag else None,
                )

            return build

        builds[h] = _make_build()

    return builds
