RUYI = ruyi_plugin_rev(1)

load("ruyi-build://lib/schedule.star", "schedule_builds")
load("ruyi-build://recipes/buddy-cli/_common.star", "buddy_cli_build")

data = RUYI.load_toml(
    "ruyi-build-data://recipes/buddy-cli/upstream-20261206.toml",
)
schedule_builds(RUYI, buddy_cli_build(data))
