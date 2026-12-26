#!/bin/sh
# Xcode Cloud runs this after every xcodebuild action. Check a finished archive
# before it is distributed: the app and the notification extension share
# Keychain items through a group whose team prefix is filled in at build time.
# Without the prefix the app installs but can't decrypt codes in the background.
set -eu

[ "${CI_XCODEBUILD_ACTION:-}" = archive ] || exit 0
if [ "${CI_XCODEBUILD_EXIT_CODE:-0}" != 0 ]; then
  echo "Archive failed; nothing to check."
  exit 0
fi

ios_dir=$(cd "$(dirname "$0")/.." && pwd)
python3 - "${CI_ARCHIVE_PATH:?}" "$ios_dir/../../.release-please-manifest.json" <<'PY'
import json
import pathlib
import plistlib
import re
import sys

app = pathlib.Path(sys.argv[1]) / "Products/Applications/Pux.app"
version = json.loads(pathlib.Path(sys.argv[2]).read_text())["."]
errors = []
for bundle in (app, app / "PlugIns/NotificationService.appex"):
    info = plistlib.loads((bundle / "Info.plist").read_bytes())
    found = info.get("CFBundleShortVersionString")
    group = info.get("PuxKeychainAccessGroup", "")
    print(f"{bundle.name}: version {found}, build {info.get('CFBundleVersion')}, keychain group {group!r}")
    if found != version:
        errors.append(f"{bundle.name} has version {found}, expected {version}")
    if not re.fullmatch(r"[A-Z0-9]{10}\.xyz\.vidur\.pux\.shared", group):
        errors.append(f"{bundle.name} has no team prefix in PuxKeychainAccessGroup: {group!r}")
for error in errors:
    print(f"error: {error}", file=sys.stderr)
sys.exit(1 if errors else 0)
PY
