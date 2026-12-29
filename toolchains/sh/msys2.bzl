"""Repository rule that assembles a minimal MSYS2 tree for a hermetic bash."""

_BUILD = """\
load("@rules_shell//shell/toolchains:sh_toolchain.bzl", "sh_toolchain")

sh_toolchain(
    name = "bash",
    launcher = "@bazel_tools//tools/launcher",
    launcher_maker = "@bazel_tools//tools/launcher:launcher_maker",
    path = "{bash}",
)

toolchain(
    name = "toolchain",
    target_compatible_with = ["@platforms//os:windows"],
    toolchain = ":bash",
    toolchain_type = "@rules_shell//shell:toolchain_type",
    visibility = ["//visibility:public"],
)
"""

# Non-interactive bash sources $BASH_ENV. With BASH_ENV=/etc/bazel_bash_env.sh,
# "#!/usr/bin/env bash" scripts find this tree's bash instead of the BAZEL_SH
# one that comes earlier on a test's PATH.
_BASH_ENV = 'PATH="/usr/bin:${PATH}"\n'

# Every package has these at its root.
_PACMAN_METADATA = [".BUILDINFO", ".INSTALL", ".MTREE", ".PKGINFO"]

def _msys2_repository_impl(rctx):
    for url, sha256 in rctx.attr.packages.items():
        rctx.download_and_extract(url = url, sha256 = sha256)
    for f in _PACMAN_METADATA:
        rctx.delete(f)

    # MSYS2 maps / to the parent of the usr/bin that holds msys-2.0.dll.
    rctx.file("etc/bazel_bash_env.sh", _BASH_ENV, executable = False)

    bash = rctx.path("usr/bin/bash.exe")
    if not bash.exists:
        fail("usr/bin/bash.exe is missing: packages must include bash and msys2-runtime")

    # sh_toolchain.path must be absolute, so it points into the output base.
    rctx.file(
        "BUILD.bazel",
        _BUILD.format(bash = str(bash).replace("\\", "/")),
        executable = False,
    )

msys2_repository = repository_rule(
    implementation = _msys2_repository_impl,
    attrs = {
        "packages": attr.string_dict(
            doc = "MSYS2 package URL to sha256. All packages are extracted into one tree.",
            mandatory = True,
        ),
    },
    doc = "Assembles a minimal MSYS2 tree from pacman packages, with a bash sh_toolchain.",
)
