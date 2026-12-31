# Common backbone for versioned buddy-cli repack recipes.
#
# Usage from a thin stub:
#
#     RUYI = ruyi_plugin_rev(1)
#     load("ruyi-build://lib/schedule.star", "schedule_builds")
#     load("ruyi-build://recipes/buddy-cli/_common.star", "buddy_cli_build")
#
#     data = RUYI.load_toml(
#         "ruyi-build-data://recipes/buddy-cli/upstream-20261206.toml")
#     schedule_builds(RUYI, buddy_cli_build(data))
#
# ``buddy_cli_build`` returns a ``{host: build_function}`` dict from the
# TOML data.  The stub is responsible for loading the data and scheduling
# the builds -- the backbone is a pure helper with no side effects.

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/docker.star", "docker_run")
load("ruyi-build://lib/images.star", "pkgbuilder_image_tag")
load("ruyi-build://lib/paths.star", "repo_host_path")

_HOSTS = ["x86_64", "riscv64"]


def buddy_cli_invocation(ctx, config, arch, builder_tag = None):
    """Plan a ``ruyi-build-buddy-cli-inner`` run.

    Uses the unified builder image since the repack only needs the standard
    shell tools already present there.  The inner script downloads the
    upstream binary directly from ``SRC_URI`` and verifies its checksum.
    """

    if arch not in _HOSTS:
        fail(
            "buddy_cli_invocation: arch must be x86_64 or riscv64 "
            + "(got %r)" % arch,
        )

    _required = ["P", "PV", "RUYI_DATESTAMP", "SOURCE_EPOCH", "UPSTREAM_VERSION"]
    for k in _required:
        if k not in config:
            fail("buddy_cli_invocation: config is missing required key %r" % k)

    arch_config = config[arch]
    _required_arch = [
        "source_url",
        "source_size",
        "source_sha256",
    ]
    for k in _required_arch:
        if k not in arch_config:
            fail(
                "buddy_cli_invocation: config[%r] is missing required key %r" %
                (arch, k),
            )

    image = builder_tag if builder_tag else pkgbuilder_image_tag("unified", "amd64")

    mounts_ro = [
        (
            ctx.repo_path("recipes/buddy-cli/ruyi-build-buddy-cli-inner"),
            "/usr/local/bin/ruyi-build-buddy-cli-inner",
        ),
    ]

    artifact_glob = "buddy-cli-%s.linux-%s.tar.zst" % (config["PV"], arch)
    env = {
        "P": config["P"],
        "PV": config["PV"],
        "RUYI_DATESTAMP": config["RUYI_DATESTAMP"],
        "SOURCE_EPOCH": config["SOURCE_EPOCH"],
        "UPSTREAM_VERSION": config["UPSTREAM_VERSION"],
        "SRC_URI": arch_config["source_url"],
        "SRC_SIZE": str(arch_config["source_size"]),
        "SRC_SHA256": arch_config["source_sha256"],
        "SRC_FILE": "/tmp/buddy-cli-upstream",
    }

    return ctx.subprocess(
        argv = docker_run(
            image = image,
            mounts_rw = [
                (repo_host_path(ctx, "out"), "/out"),
            ],
            mounts_ro = mounts_ro,
            env = env,
            argv = [
                "ruyi-build-buddy-cli-inner",
                arch,
            ],
        ),
        cwd = ctx.repo_root,
        produces = [ctx.artifact(glob = artifact_glob)],
    )


def buddy_cli_build(data, hosts = None):
    """Return a ``{host: build_function}`` dict for a buddy-cli repack.

    ``hosts`` defaults to x86_64 and riscv64.
    """
    if hosts == None:
        hosts = list(_HOSTS)

    builds = {}
    for h in hosts:
        if h not in _HOSTS:
            fail(
                "buddy_cli_build: unknown host %r (known: %s)" %
                (h, ", ".join(_HOSTS)),
            )

        def _make_build(_host = h):
            def build(ctx):
                builder_tag = ctx.var("builder_tag", default = "")
                builder_tag = builder_tag if builder_tag else None

                return buddy_cli_invocation(
                    ctx,
                    config = data,
                    arch = _host,
                    builder_tag = builder_tag,
                )

            return build

        builds[h] = _make_build()

    return builds
