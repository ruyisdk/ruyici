RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/wlink/_common.star", "wlink_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/wlink/upstream-20250524.toml",
)
schedule_builds(RUYI, wlink_build(data))
