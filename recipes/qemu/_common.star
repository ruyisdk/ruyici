# Common backbone for versioned qemu build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/qemu/_common.star", "qemu_build")
#
#     _CONFIG = { ... }
#     schedule_builds(RUYI, qemu_build(_CONFIG))
#
# ``qemu_build`` returns a ``{host: build_function}`` dict from the
# inline config dict.  One build is scheduled per supported host (an
# ``<os>-<arch>`` combination such as ``linux-riscv64``), named after
# the host.  The ``flavor`` user var is chosen at build time.  The stub
# is responsible for scheduling the builds -- the backbone is a pure
# helper with no side effects.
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

# Per-host build characteristics. ``host`` is the canonical Ruyi
# ``<os>-<arch>`` combination; currently only Linux hosts are supported,
# all of which build in the unified container on the amd64 CI box.
_HOSTS = {
    "linux-x86_64": {"os": "linux", "arch": "x86_64"},
    "linux-aarch64": {"os": "linux", "arch": "aarch64"},
    "linux-riscv64": {"os": "linux", "arch": "riscv64"},
}
_DEFAULT_HOSTS = ["linux-x86_64", "linux-aarch64", "linux-riscv64"]

# The qemu "system" flavor ships a share/ tree of firmware blobs and
# data files that carry no host ABI surface worth scanning.
_QEMU_SYSTEM_ABI_SCAN_EXCLUDES = [
    "share",
]


def qemu_invocation(
        ctx,
        config,
        host,
        flavor,
        src_tarball = None,
        sources = (),
        builder_tag = None):
    """Plan a ``ruyi-build-qemu-inner`` run for ``host``.

    ``host`` is a canonical Ruyi ``<os>-<arch>`` host such as
    ``linux-riscv64``.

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

    Artifact globs are derived from ``host`` and ``flavor``:

    * ``both`` or ``system`` -> ``qemu-system-riscv-<flavor>-*.<host>.tar.zst``
    * ``both`` or ``user``   -> ``qemu-user-riscv-<flavor>-*.<host>.tar.zst``
    """

    if host not in _HOSTS:
        fail(
            "qemu_invocation: unknown host %r (known: %s)" %
            (host, ", ".join(sorted(_HOSTS))),
        )
    host_spec = _HOSTS[host]
    arch = host_spec["arch"]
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
            glob = "qemu-system-riscv-%s-*.%s.tar.zst" % (build_flavor, host),
            exclude = _QEMU_SYSTEM_ABI_SCAN_EXCLUDES,
        ))
    if flavor in ("both", "user"):
        produces.append(ctx.artifact(
            glob = "qemu-user-riscv-%s-*.%s.tar.zst" % (build_flavor, host),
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


def qemu_build(data, source_atom = None, hosts = None):
    """Return a ``{host: build_function}`` dict for a qemu build.

    ``data`` is the inline config dict defined by the stub.  Expected
    keys match the ``qemu_invocation`` required config.

    The ``flavor`` user var (default ``both``) is read at build time.
    One build is returned per host, named after the host.

    The build source is resolved in this order:

    * a local ``src`` user var, when given, names a tarball to mount
      as-is (the override path for iterating on an unpublished tree);
    * otherwise ``source_atom`` is resolved by ruyi core against the
      recipe's declared package index via ``ctx.source(...)``, and the
      resolved tarball is both mounted for the inner script and declared
      to the runner so it is fetched and verified beforehand.

    A recipe with neither a ``src`` override nor a ``source_atom`` has no
    source to build and fails at plan time.

    ``hosts`` defaults to the supported Linux hosts:
    ``linux-x86_64``, ``linux-aarch64`` and ``linux-riscv64``.
    """
    if hosts == None:
        hosts = list(_DEFAULT_HOSTS)

    builds = {}
    for h in hosts:
        if h not in _HOSTS:
            fail(
                "qemu_build: unknown host %r (known: %s)" %
                (h, ", ".join(sorted(_HOSTS))),
            )

        def _make_build(_host = h):
            def build(ctx):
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
                    host = _host,
                    flavor = flavor,
                    src_tarball = src_tarball,
                    sources = sources,
                    builder_tag = builder_tag,
                )

            return build

        builds[h] = _make_build()

    return builds
