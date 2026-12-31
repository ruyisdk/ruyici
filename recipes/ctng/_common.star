# Common backbone for versioned ct-ng toolchain recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/ctng/_common.star", "ctng_toolchain")
#
#     data = RUYI.load_toml(
#         "ruyi-build-data://recipes/ctng/gnu-upstream-0.20260201.0.toml")
#     schedule_builds(RUYI, ctng_toolchain(data))
#
# ``ctng_toolchain`` returns a ``{host: build_function}`` dict from the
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
# must live inside the project (the inner scripts and config files) are
# passed in already resolved by the recipe.

# Gitignore-style paths to keep out of the ABI scan of ct-ng result
# tarballs. The target sysroot and the split debug tree are not part of
# the shipped host toolchain's ABI surface, and the GCC-internal
# target libraries under lib/gcc/.../lib*/ are target objects rather
# than host binaries.
_CTNG_ABI_SCAN_EXCLUDES = [
    "sysroot/",
    "debug-root/",
    "**/lib/gcc/**/lib*/",
]


def ctng_invocation(
        ctx,
        defconfig_path,
        artifact_globs,
        host_triplet = "",
        host_suffix = "",
        tarball_name = "",
        datestamp = "",
        builder_tag = None,
        containerize = True,
        build_volume = "",
        work_dir = "",
        debug = False):
    """Plan a ``ruyi-build-ctng-inner`` run for one defconfig.

    Mirrors the mount set of the legacy ``ruyi-build-ctng`` wrapper:
    ``out``, ``prefix`` and ``src`` (rw), ``toolchain-patches`` (ro), plus
    the inner script and the defconfig (ro). ``/work`` is an ephemeral
    container tmpfs by default; when ``work_dir`` is non-empty (an absolute
    host path that should already exist), it is bind-mounted rw at
    ``/work`` instead. The build log is exported to
    ``/out/logs/<build-id>.build.log.zst``.

    ``artifact_globs`` is a list of glob patterns (evaluated under the
    project's ``output_dir``) identifying the tarballs produced by this
    defconfig. Callers should pass a glob specific enough not to match
    unrelated artifacts from previous runs.

    If ``host_triplet`` is non-empty, the inner script appends
    ``CT_CANADIAN=y`` and ``CT_HOST="<triplet>"`` to the defconfig
    before invoking ct-ng, so that a single seed defconfig can serve
    both native (x86_64) and cross (aarch64, riscv64) builds.

    If ``tarball_name`` is non-empty, the inner script overrides
    ``CT_TARBALL_RESULT_FILENAME`` so the result tarball is named
    ``<tarball_name>-<datestamp>.<host_suffix>.tar.*`` instead of the
    seed's pkgversion-derived name. ``datestamp`` and ``host_suffix``
    (e.g. ``"linux-x86_64"``, ``"darwin-aarch64"``) are required in that
    case.

    If ``containerize`` is false, the build runs directly on the host
    via the ``ruyi-build-ctng-inner-darwin`` script instead of docker;
    ``build_volume`` (a case-sensitive volume hosting the heavy working
    directories) is required in that case, and ``builder_tag`` is
    ignored. The result tarballs still land in the project's
    ``output_dir``.

    If ``debug`` is true, ``CT_DEBUG_CT`` and ``CT_DEBUG_CT_SAVE_STEPS``
    are appended to the rendered defconfig.
    """

    if work_dir and not work_dir.startswith("/"):
        fail(
            "ctng_invocation: work_dir must be an absolute host path "
            + "(got %r)" % work_dir,
        )

    if tarball_name:
        log_name = "%s-%s.%s" % (tarball_name, datestamp, host_suffix)
    else:
        log_name = defconfig_path.split("/")[-1]
        if host_suffix:
            log_name = "%s.%s" % (log_name, host_suffix)

    env = {}
    if host_triplet:
        env["CTNG_HOST_TRIPLET"] = host_triplet
    if tarball_name:
        if not datestamp or not host_suffix:
            fail(
                "ctng_invocation: datestamp and host_suffix are required "
                + "when tarball_name is set",
            )
        env["CTNG_TARBALL_NAME"] = tarball_name
        env["CTNG_DATESTAMP"] = datestamp
        env["CTNG_HOST_SUFFIX"] = host_suffix
    if debug:
        env["CTNG_DEBUG"] = "y"

    if not containerize:
        if not build_volume:
            fail(
                "ctng_invocation: build_volume is required for "
                + "non-containerized builds",
            )
        env["CTNG_BUILD_VOLUME"] = build_volume
        env["CTNG_OUT_DIR"] = repo_host_path(ctx, "out")
        env["CTNG_PATCH_DIR"] = repo_host_path(ctx, "toolchain-patches")
        return ctx.subprocess(
            argv = [
                ctx.repo_path("recipes/ctng/ruyi-build-ctng-inner-darwin"),
                defconfig_path,
            ],
            cwd = ctx.repo_root,
            env = env,
            produces = [
                ctx.artifact(glob = g, exclude = _CTNG_ABI_SCAN_EXCLUDES)
                for g in artifact_globs
            ],
        )

    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    env["CTNG_LOG_PATH"] = "/out/logs/%s.build.log.zst" % log_name

    mounts_rw = [
        (repo_host_path(ctx, "out"), "/out"),
        (repo_host_path(ctx, "prefix"), "/opt/ruyi"),
        (repo_host_path(ctx, "src"), "/src"),
    ]
    if work_dir:
        mounts_rw.append((work_dir, "/work"))

    return ctx.subprocess(
        argv = docker_run(
            image = image,
            mounts_rw = mounts_rw,
            mounts_ro = [
                (repo_host_path(ctx, "toolchain-patches"), "/patches"),
                (
                    ctx.repo_path("recipes/ctng/ruyi-build-ctng-inner"),
                    "/usr/local/bin/ruyi-build-ctng-inner",
                ),
                (defconfig_path, "/tmp/seed.defconfig"),
            ],
            tmpfs = [] if work_dir else ["/work"],
            env = env,
            argv = ["ruyi-build-ctng-inner", "/tmp/seed.defconfig"],
        ),
        cwd = ctx.repo_root,
        produces = [
            ctx.artifact(glob = g, exclude = _CTNG_ABI_SCAN_EXCLUDES)
            for g in artifact_globs
        ],
    )


# Per-host build characteristics. ``triplet`` is the Canadian-cross
# CT_HOST value (empty for native builds); ``suffix`` is the optional
# suffix of the result tarball name should it differ from the canonical
# Ruyi ``host``; ``container`` selects between the containerized Linux path
# and the native macOS path.
_HOSTS = {
    "linux-x86_64": {"triplet": "", "suffix": None, "container": True},
    "linux-aarch64": {"triplet": "aarch64-linux-gnu", "suffix": None, "container": True},
    "linux-riscv64": {"triplet": "riscv64-linux-gnu", "suffix": None, "container": True},
    "darwin-aarch64": {"triplet": "", "suffix": None, "container": False},
}

# Linux hosts build in the unified container on the amd64 CI box and are
# always enabled; macOS builds must run on the Apple Silicon rig and are
# opt-in per recipe.
_DEFAULT_HOSTS = ["linux-x86_64", "linux-aarch64", "linux-riscv64"]


def ctng_toolchain(data, hosts = None):
    """Return a ``{host: build_function}`` dict for a ct-ng toolchain.

    ``data`` is the TOML-dict loaded by the stub.  Expected keys:

    * ``artifacts.<host>.globs`` — list of artifact glob patterns
    * ``defconfig`` — relative path to the seed ``.defconfig.in`` file
      under the recipe project root (via ``ctx.repo_path``)
    * ``tarball_name`` (optional) — if present, result tarballs are
      named ``<tarball_name>-<datestamp>.<os>-<arch>.tar.*`` instead of
      the seed's pkgversion-derived name
    * ``datestamp`` (optional) — required iff ``tarball_name`` is set

    ``hosts`` defaults to the containerized Linux hosts; pass an explicit
    list to opt into additional hosts such as ``darwin-aarch64``.

    Recognized build parameters (``ruyi admin build-package -v``):

    * ``builder_tag`` — container image override (Linux hosts)
    * ``build_volume`` — case-sensitive build volume path (macOS hosts,
      default ``/Volumes/RuyiSDKBuild``)
    * ``work_dir`` — optional absolute host directory bind-mounted at
      ``/work`` (Linux hosts; must already exist). Defaults to an
      ephemeral container tmpfs.
    * ``ctng_debug`` — if set to a non-empty value other than ``"0"``,
      enable ``CT_DEBUG_CT`` and ``CT_DEBUG_CT_SAVE_STEPS``
    """
    if hosts == None:
        hosts = _DEFAULT_HOSTS

    defconfig_rel = data["defconfig"]
    tarball_name = data.get("tarball_name", "")
    datestamp = data.get("datestamp", "")
    if tarball_name and not datestamp:
        fail("ctng_toolchain: datestamp is required when tarball_name is set")

    builds = {}
    for h in hosts:
        if h not in _HOSTS:
            fail("ctng_toolchain: unknown host %r (known: %s)" % (h, ", ".join(sorted(_HOSTS))))
        spec = _HOSTS[h]
        globs = data["artifacts"][h]["globs"]

        def _make_build(_host = h, _spec = spec, _globs = globs):
            def build(ctx):
                builder_tag = ctx.var("builder_tag", default = "")
                suffix = _spec.get("suffix", None)
                if not suffix:
                    suffix = _host
                return ctng_invocation(
                    ctx,
                    defconfig_path = ctx.repo_path(defconfig_rel),
                    artifact_globs = _globs,
                    host_triplet = _spec["triplet"],
                    host_suffix = suffix,
                    tarball_name = tarball_name,
                    datestamp = datestamp,
                    builder_tag = builder_tag if builder_tag else None,
                    containerize = _spec["container"],
                    build_volume = ctx.var("build_volume", default = "/Volumes/RuyiSDKBuild"),
                    work_dir = ctx.var("work_dir", default = ""),
                    debug = ctx.var("ctng_debug", default = "") not in ("", "0"),
                )

            return build

        builds[h] = _make_build()

    return builds
