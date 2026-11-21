"""Verify installed SDK and app versions against the project's version pins."""

import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def output(command):
    try:
        return subprocess.check_output(
            command, cwd=ROOT, text=True, stderr=subprocess.STDOUT, timeout=60
        )
    except (OSError, subprocess.SubprocessError):
        raise ValueError(f"Cannot read {command[0]} version; see SETUP.md") from None


def require(name, actual, expected):
    if actual != expected:
        raise ValueError(f"{name}: expected {expected}, found {actual}; see SETUP.md")
    print(f"OK: {name} {actual}")


def check():
    mobile = ROOT / "apps/mobile"
    manifest_version = re.search(
        r"^version: (\S+)$", (mobile / "pubspec.yaml").read_text(), re.M
    )
    code_version = re.search(
        r"const appVersion = '([^']+)';",
        (mobile / "lib/app/app_version.dart").read_text(),
    )
    if manifest_version is None or code_version is None:
        raise ValueError("Cannot parse app version")
    require("App version", code_version.group(1), manifest_version.group(1))

    expected_python = (ROOT / ".python-version").read_text().strip()
    require("Python", ".".join(map(str, sys.version_info[:3])), expected_python)

    expected_flutter = json.loads((ROOT / ".fvmrc").read_text())["flutter"]
    flutter = json.loads(output(["flutter", "--version", "--machine"]))
    require("Flutter", flutter["frameworkVersion"], expected_flutter)

    # Flutter pins its bundled Dart; reject a different dart binary on PATH.
    dart = re.search(r"Dart SDK version: (\S+)", output(["dart", "--version"]))
    if dart is None:
        raise ValueError("Cannot parse Dart version; see SETUP.md")
    require("Dart", dart.group(1), flutter["dartSdkVersion"].split()[0])


if __name__ == "__main__":
    try:
        check()
    except (ValueError, KeyError, OSError) as error:
        sys.exit(f"ERROR: {error}")
