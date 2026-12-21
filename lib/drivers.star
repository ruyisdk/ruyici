# Per-driver Starlark helpers.
#
# Each ``*_invocation`` function encapsulates the mounts and inner-binary
# argv for one legacy ``ruyi-build-*`` outer script.
#
# Host paths are deliberately assembled from ``ctx.repo_root`` as plain
# strings (via ``repo_host_path``) rather than realpath-resolved through
# ``ctx.repo_path(...)``; this is important for directories such as
# ``work/`` which are commonly symlinked to a tmpfs. Paths that genuinely
# must live inside the project (the inner scripts and config files) are
# passed in already resolved by the recipe.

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
        builder_tag = None):
    """Plan a ``ruyi-build-qemu-inner`` run.

    Mirrors the mount set of the legacy ``ruyi-build-qemu`` wrapper:
    ``out`` and ``work`` (rw), the inner script and the optional source
    tarball (ro), and ``/tmp/mem`` as a real tmpfs. Configuration that
    the legacy wrapper read from a sourced shell file is passed as
    environment variables instead; ``config`` is a dict of those
    variables and must carry at least:

    ``build_flavor``, ``P``, ``PV``, ``RUYI_DATESTAMP``, ``srcfile``,
    ``SRC_URI``, ``pkgversion``, ``USER_TARGETS``, ``SYSTEM_TARGETS``.

    Additional optional keys such as ``TAR_STRIP_COMPONENTS`` and
    ``USE_MEM`` may also be included and are passed through verbatim.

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
        "SRC_URI",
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
    )


def llvm_invocation(ctx, config, arch, src_tarball = None, builder_tag = None):
    """Plan a ``ruyi-build-llvm-inner`` run.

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

    Artifact glob is derived from ``arch``:

    ``{P}.ruyi-{RUYI_DATESTAMP}.linux-{arch}.tar.zst``
    """

    if arch not in ("x86_64", "aarch64", "riscv64"):
        fail("llvm_invocation: arch must be one of x86_64/aarch64/riscv64 (got %r)" % arch)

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

    artifact_glob = "%s.ruyi-%s.linux-%s.tar.zst" % (
        config["P"],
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
    )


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
