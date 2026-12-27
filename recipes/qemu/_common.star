# Common backbone for versioned qemu build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://recipes/qemu/_common.star", "qemu_build")
#
#     _CONFIG = { ... }
#     for name, fn in qemu_build(_CONFIG).items():
#         RUYI.build.schedule_build(fn, name = name)
#
# ``qemu_build`` returns a ``{name: build_function}`` dict from the
# inline config dict.  The scheduled name is derived as
# ``qemu-<build_flavor>-<RUYI_DATESTAMP>``.  Unlike the host-multiplexed
# backbones, qemu schedules a single build whose target ``arch`` and
# ``flavor`` are chosen at build time via the ``arch`` and ``flavor``
# user vars.  The stub is responsible for scheduling the builds -- the
# backbone is a pure helper with no side effects.
#
# Host paths are deliberately assembled from ``ctx.repo_root`` as plain
# strings (via ``repo_host_path``) rather than realpath-resolved through
# ``ctx.repo_path(...)``; this is important for directories such as
# ``work/`` which are commonly symlinked to a tmpfs. Paths that genuinely
# must live inside the project (the inner script) are passed in already
# resolved by the recipe.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/docker.star", "docker_run")
load("ruyi-build://lib/images.star", "pkgbuilder_image_tag")
load("ruyi-build://lib/paths.star", "repo_host_path")

# The qemu "system" flavor ships a share/ tree of firmware blobs and
# data files that carry no host ABI surface worth scanning.
_QEMU_SYSTEM_ABI_SCAN_EXCLUDES = [
    "share",
]


def qemu_invocation(
        ctx,
        config,
        arch,
        flavor,
        src_tarball = None,
        sources = (),
        builder_tag = None):
    """Plan a ``ruyi-build-qemu-inner`` run.

    Mirrors the mount set of the legacy ``ruyi-build-qemu`` wrapper:
    ``out`` and ``work`` (rw), the inner script and the optional source
    tarball (ro), and ``/tmp/mem`` as a real tmpfs. Configuration that
    the legacy wrapper read from a sourced shell file is passed as
    environment variables instead; ``config`` is a dict of those
    variables and must carry at least:

    ``build_flavor``, ``P``, ``PV``, ``RUYI_DATESTAMP``, ``srcfile``,
    ``pkgversion``, ``USER_TARGETS``, ``SYSTEM_TARGETS``.

    Additional optional keys such as ``TAR_STRIP_COMPONENTS`` and
    ``USE_MEM`` may also be included and are passed through verbatim.

    When ``sources`` is given it is forwarded to ``ctx.subprocess`` so
    the runner fetches and verifies each declared source before the
    build; the caller is expected to also pass the resolved tarball path
    as ``src_tarball`` so it gets mounted at ``/tmp/src.tar.xz``.

    Artifact globs are derived from ``arch`` and ``flavor``:

    * ``both`` or ``system`` -> ``qemu-system-riscv-<flavor>-*.linux-<arch>.tar.zst``
    * ``both`` or ``user``   -> ``qemu-user-riscv-<flavor>-*.linux-<arch>.tar.zst``
    """

    if flavor not in ("both", "system", "user"):
        fail("qemu_invocation: flavor must be one of both/system/user (got %r)" % flavor)

    _required = [
        "build_flavor",
        "P",
        "PV",
        "RUYI_DATESTAMP",
        "srcfile",
        "pkgversion",
        "USER_TARGETS",
        "SYSTEM_TARGETS",
    ]
    for k in _required:
        if k not in config:
            fail("qemu_invocation: config is missing required key %r" % k)

    build_flavor = config["build_flavor"]
    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    mounts_ro = [
            (
                ctx.repo_path("recipes/qemu/ruyi-build-qemu-inner"),
                "/usr/local/bin/ruyi-build-qemu-inner",
            ),
    ]
    if src_tarball:
        mounts_ro.append((src_tarball, "/tmp/src.tar.xz"))

    produces = []
    if flavor in ("both", "system"):
        produces.append(ctx.artifact(
            glob = "qemu-system-riscv-%s-*.linux-%s.tar.zst" % (build_flavor, arch),
            exclude = _QEMU_SYSTEM_ABI_SCAN_EXCLUDES,
        ))
    if flavor in ("both", "user"):
        produces.append(ctx.artifact(
            glob = "qemu-user-riscv-%s-*.linux-%s.tar.zst" % (build_flavor, arch),
        ))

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
                "ruyi-build-qemu-inner",
                "",
                arch,
                flavor,
            ],
        ),
        cwd = ctx.repo_root,
        produces = produces,
        sources = sources,
    )


def qemu_build(data, source_atom = None):
    """Return a ``{name: build_function}`` dict for a qemu build.

    ``data`` is the inline config dict defined by the stub.  Expected
    keys match the ``qemu_invocation`` required config.  The scheduled
    name is derived as ``qemu-<build_flavor>-<RUYI_DATESTAMP>``.

    The build's target ``arch`` (default ``x86_64``) and ``flavor``
    (default ``both``) are read from the user vars of the same name at
    build time.

    The build source is resolved in this order:

    * a local ``src`` user var, when given, names a tarball to mount
      as-is (the override path for iterating on an unpublished tree);
    * otherwise ``source_atom`` is resolved by ruyi core against the
      recipe's declared package index via ``ctx.source(...)``, and the
      resolved tarball is both mounted for the inner script and declared
      to the runner so it is fetched and verified beforehand.

    A recipe with neither a ``src`` override nor a ``source_atom`` has no
    source to build and fails at plan time.
    """

    name = "qemu-%s-%s" % (data["build_flavor"], data["RUYI_DATESTAMP"])

    def build(ctx):
        arch = ctx.var("arch", default = "x86_64")
        flavor = ctx.var("flavor", default = "both")
        builder_tag = ctx.var("builder_tag", default = "")
        builder_tag = builder_tag if builder_tag else None

        src_override = ctx.var("src", default = "")
        if src_override:
            src_tarball = src_override
            sources = []
        elif source_atom:
            src = ctx.source(source_atom)
            src_tarball = src.path
            sources = [src]
        else:
            fail(
                "qemu_build: no source to build; declare a source_atom in " +
                "the recipe or pass -v src=/path/to/tarball",
            )

        return qemu_invocation(
            ctx,
            config = data,
            arch = arch,
            flavor = flavor,
            src_tarball = src_tarball,
            sources = sources,
            builder_tag = builder_tag,
        )

    return {name: build}
