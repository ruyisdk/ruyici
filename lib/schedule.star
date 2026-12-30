# Build-scheduling helper shared by recipe stubs.
#
# Starlark forbids ``for`` statements at module top level, so recipe stubs
# cannot iterate over the build mapping returned by their backbone directly.

def schedule_builds(ruyi, builds):
    """Schedule every build in a ``{name: build_function}`` mapping."""

    for name, fn in builds.items():
        ruyi.build.schedule_build(fn, name = name)
