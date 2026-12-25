#!/bin/sh
# Xcode Cloud runs this after cloning, before it resolves packages and builds.
# The committed project carries whatever version it was last generated with, so
# regenerate it with the release version. Setup: native/ios/README.md.
set -eu

ios_dir=$(cd "$(dirname "$0")/.." && pwd)
manifest="$ios_dir/../../.release-please-manifest.json"
version=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["."])' "$manifest")

if [ -n "${CI_TAG:-}" ] && [ "${CI_TAG#v}" != "$version" ]; then
  echo "error: tag $CI_TAG does not match manifest version $version" >&2
  exit 1
fi

MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="${CI_BUILD_NUMBER:?}" \
  python3 "$ios_dir/scripts/generate_xcodeproj.py"
echo "Building pux $version ($CI_BUILD_NUMBER)"
