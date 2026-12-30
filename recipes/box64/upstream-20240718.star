# box64 upstream 20240718 (v0.3.0 release)

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/box64/_common.star", "box64_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/box64/upstream-20240718.toml",
)
schedule_builds(RUYI, box64_build(data))
