# Common backbone for versioned llvm build recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/llvm/_common.star", "llvm_build")
#
#     _CONFIG = { ... }
#     schedule_builds(RUYI, llvm_build(_CONFIG))
#
# ``llvm_build`` returns a ``{host: build_function}`` dict from the
# inline config dict.  One build is scheduled per supported host (an
# ``<os>-<arch>`` combination such as ``linux-riscv64``), named after
# the host.  The stub is responsible for scheduling the builds -- the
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

# Per-host build characteristics. ``host`` is the canonical Ruyi
# ``<os>-<arch>`` combination; currently only Linux hosts are supported,
# all of which build in the unified container on the amd64 CI box.
_HOSTS = {
    "linux-x86_64": {"os": "linux", "arch": "x86_64"},
    "linux-aarch64": {"os": "linux", "arch": "aarch64"},
    "linux-riscv64": {"os": "linux", "arch": "riscv64"},
}
_DEFAULT_HOSTS = ["linux-x86_64", "linux-aarch64", "linux-riscv64"]


def llvm_invocation(
        ctx,
        config,
        host,
        src_tarball = None,
        sources = (),
        builder_tag = None):
    """Plan a ``ruyi-build-llvm-inner`` run for ``host``.

    ``host`` is a canonical Ruyi ``<os>-<arch>`` host such as
    ``linux-riscv64``.

    Mirrors the mount set of the legacy ``ruyi-build-llvm`` wrapper:
    ``out`` and ``work`` (rw), the inner script and the optional source
    tarball (ro), and ``/tmp/mem`` as a real tmpfs. Configuration that
    the legacy wrapper read from a sourced shell file is passed as
    environment variables instead; ``config`` is a dict of those
    variables and must carry at least:

    ``P``, ``PV``, ``RUYI_DATESTAMP``, ``SRC_URI``.

    Additional optional keys such as ``TAR_STRIP_COMPONENTS``,
    ``LLVM_VENDOR``, ``CLANG_VENDOR``, ``CLANG_REPOSITORY_STRING``, and
    ``BUG_REPORT_URL`` may also be included and are passed through
    verbatim.

    When ``sources`` is given it is forwarded to ``ctx.subprocess`` so
    the runner fetches and verifies each declared source before the
    build; the caller is expected to also pass the resolved tarball path
    as ``src_tarball`` so it gets mounted at ``/tmp/src.tar.xz``.

    Artifact glob is derived from ``host``:

    ``{P}-ruyi.{RUYI_DATESTAMP}.{host}.tar.zst``
    """

    if host not in _HOSTS:
        fail(
            "llvm_invocation: unknown host %r (known: %s)" %
            (host, ", ".join(sorted(_HOSTS))),
        )
    host_spec = _HOSTS[host]
    arch = host_spec["arch"]

    _required = [
        "P",
        "PV",
        "RUYI_DATESTAMP",
        "SRC_URI",
    ]
    for k in _required:
        if k not in config:
            fail("llvm_invocation: config is missing required key %r" % k)

    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    mounts_ro = [
            (
                ctx.repo_path("recipes/llvm/ruyi-build-llvm-inner"),
                "/usr/local/bin/ruyi-build-llvm-inner",
            ),
    ]
    if src_tarball:
        mounts_ro.append((src_tarball, "/tmp/src.tar.xz"))

    artifact_glob = "%s-ruyi.%s.%s.tar.zst" % (
        config["P"],
        config["RUYI_DATESTAMP"],
        host,
    )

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
                "ruyi-build-llvm-inner",
                "",
                arch,
            ],
        ),
        cwd = ctx.repo_root,
        produces = [ctx.artifact(glob = artifact_glob)],
        sources = sources,
    )


def llvm_build(data, source_atom = None, hosts = None):
    """Return a ``{host: build_function}`` dict for an llvm build.

    ``data`` is the inline config dict defined by the stub.  Expected
    keys match the ``llvm_invocation`` required config: ``P``, ``PV``,
    ``RUYI_DATESTAMP``, ``SRC_URI``.  ``TAR_STRIP_COMPONENTS`` and the
    vendor-string keys are optional.

    The build source is resolved in this order:

    * a local ``src`` user var, when given, names a tarball to mount
      as-is (the override path for iterating on an unpublished tree);
    * otherwise ``source_atom``, when given, is resolved by ruyi core
      against the recipe's declared package index via
      ``ctx.source(...)``, and the resolved tarball is both mounted for
      the inner script and declared to the runner so it is fetched and
      verified beforehand;
    * otherwise the inner script falls back to downloading ``SRC_URI``.

    ``hosts`` defaults to the supported Linux hosts:
    ``linux-x86_64``, ``linux-aarch64`` and ``linux-riscv64``.
    """
    if hosts == None:
        hosts = list(_DEFAULT_HOSTS)

    builds = {}
    for h in hosts:
        if h not in _HOSTS:
            fail(
                "llvm_build: unknown host %r (known: %s)" %
                (h, ", ".join(sorted(_HOSTS))),
            )

        def _make_build(_host = h):
            def build(ctx):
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
                    src_tarball = None
                    sources = []

                return llvm_invocation(
                    ctx,
                    config = data,
                    host = _host,
                    src_tarball = src_tarball,
                    sources = sources,
                    builder_tag = builder_tag,
                )

            return build

        builds[h] = _make_build()

    return builds
