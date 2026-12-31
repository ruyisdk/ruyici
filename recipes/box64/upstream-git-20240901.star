# box64 upstream-git 20240901 (snapshot)

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/box64/_common.star", "box64_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/box64/upstream-git-20240901.toml",
)
schedule_builds(RUYI, box64_build(data, source_atom = "source/box64(==0.3.1-pre.ruyi.20240901+git.9178effd)"))
