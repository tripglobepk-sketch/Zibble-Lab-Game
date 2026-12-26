#!/usr/bin/env python3
"""Builds a single self-contained Luau test bundle from the Roblox modules.

It wraps Config, Util and Economy module bodies in closures so the pure
economy logic can run under the standalone `luau` CLI (GitHub Actions).
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHARED = ROOT / "src" / "ReplicatedStorage" / "ZibbleShared"


def read(path: pathlib.Path) -> str:
    return path.read_text(encoding="utf-8")


def strip_require(source: str, name: str) -> str:
    pattern = re.compile(
        r"^\s*local\s+" + name + r"\s*=\s*require\(script\.Parent\." + name + r"\)\s*$",
        re.MULTILINE,
    )
    return pattern.sub("", source)


def wrap(source: str) -> str:
    return "(function()\n" + source + "\nend)()"


def main() -> int:
    config = read(SHARED / "Config.luau")
    util = read(SHARED / "Util.luau")
    economy = strip_require(strip_require(read(SHARED / "Economy.luau"), "Config"), "Util")
    tests = read(ROOT / "tests" / "economy_tests.luau")

    parts = [
        "-- AUTO-GENERATED bundled test file (Config + Util + Economy + tests)\n",
        "local Config = " + wrap(config) + "\n",
        "local Util = " + wrap(util) + "\n",
        "local Economy = " + wrap(economy) + "\n",
        tests,
        "\n",
    ]
    sys.stdout.write("".join(parts))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
