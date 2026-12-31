# toolchain: gnu-upstream 0.20261231.0

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/ctng/_common.star", "ctng_toolchain")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/ctng/gnu-upstream-0.20261231.0.toml",
)
schedule_builds(RUYI, ctng_toolchain(data))
