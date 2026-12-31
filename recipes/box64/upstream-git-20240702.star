# box64 upstream-git 20240702 (snapshot)

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/box64/_common.star", "box64_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/box64/upstream-git-20240702.toml",
)
schedule_builds(RUYI, box64_build(data, source_atom = "source/box64(==0.2.9-pre.ruyi.20240702+git.4b0b3fc9)"))
