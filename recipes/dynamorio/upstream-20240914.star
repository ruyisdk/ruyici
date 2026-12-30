# DynamoRIO upstream 20240914

RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/dynamorio/_common.star", "dynamorio_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/dynamorio/upstream-20240914.toml",
)
schedule_builds(RUYI, dynamorio_build(data))
