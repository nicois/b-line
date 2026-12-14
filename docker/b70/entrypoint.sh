#!/usr/bin/env bash
# Entry point of the B70 image (docker/b70/Containerfile).
#   serve [server flags]  scripts/b70/serve-1card.sh (CARD, MODEL, DRAFTER, HOST, PORT, XEN_* from the environment)
#   anything else         run it with oneAPI, the 26.44 runtime and build/ on the paths (bake, probe, inspect, bash)
set -euo pipefail
cd /opt/xenithium
export PATH=/opt/xenithium/build:$PATH
if [[ "${1:-}" == serve ]]; then
  shift
  exec scripts/b70/serve-1card.sh "$@"
fi
# shellcheck disable=SC1091
source scripts/oneapi-env.sh
# shellcheck disable=SC1091
source scripts/b70/env-neo.sh
export LD_LIBRARY_PATH=$PWD/build:$LD_LIBRARY_PATH
exec "$@"
