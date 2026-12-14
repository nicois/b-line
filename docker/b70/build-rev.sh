#!/usr/bin/env bash
# Prints the revision for XEN_BUILD_REV: the last commit that touched what the image's compile reads (the paths the
# build stage of docker/b70/Containerfile copies before it compiles), plus -dirty when those paths have changes. A
# docs- or script-only commit leaves it, and so the compile's cache, unchanged. Keep PATHS in step with the Containerfile.
set -euo pipefail
cd "$(dirname "$0")/../.."
PATHS=(CMakeLists.txt cmake include src tools tests scripts/quiet-device-link.sh scripts/oneapi-env.sh
       scripts/b70/build.sh scripts/b70/env-neo.sh)
rev=$(git log -1 --format=%h -- "${PATHS[@]}" 2>/dev/null) || rev=
[ -n "$rev" ] || { echo unknown; exit 0; }
git diff --quiet HEAD -- "${PATHS[@]}" 2>/dev/null || rev+=-dirty
echo "$rev"
