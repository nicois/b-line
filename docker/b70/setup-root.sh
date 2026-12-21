#!/usr/bin/env bash
# Root steps for running our Qwen4 port of Xenithium on this host in rootful podman (docs/b70-cookbook.md, one card).
#   setup-root.sh dirs      create /barracuda/xenithium (owned by the repo's owner, readable by the llama user)
#   setup-root.sh build     build localhost/xenithium-b70:latest from this checkout (log: $DATA/build-image.log)
#   setup-root.sh bake      bake the BF16 download into the 4-bit model (cookbook step 5), in the image, no GPU
#   setup-root.sh install   API key file + quadlet into /etc, systemctl daemon-reload
set -euo pipefail
[[ $UID -eq 0 ]] || { echo "run as root (sudo $0 $*)" >&2; exit 1; }
REPO=$(cd "$(dirname "$0")/../.." && pwd)
OWNER=$(stat -c %U "$REPO")
DATA=/barracuda/xenithium
IMAGE=localhost/xenithium-b70:latest

case "${1:-}" in
  dirs)
    install -d -o "$OWNER" -g llama -m 2775 "$DATA" "$DATA/models-src" "$DATA/models"
    ls -ld "$DATA" "$DATA"/*
    ;;
  build)
    cd "$REPO"
    # the last commit that touched the compile's inputs: a docs-only commit keeps the compile's cache
    rev=$(sudo -u "$OWNER" "$REPO/docker/b70/build-rev.sh" 2>/dev/null || echo unknown)
    podman build -f docker/b70/Containerfile --build-arg XEN_BUILD_REV="$rev" --build-arg JOBS="${JOBS:-6}" \
      -t "$IMAGE" . 2>&1 | tee "$DATA/build-image.log"
    ;;
  bake)
    SRC=$DATA/models-src/Qwen4-35B-A3B
    [[ -f $SRC/config.json ]] || { echo "no $SRC/config.json: download first" >&2; exit 1; }
    podman run --rm --security-opt label=disable --user "$(stat -c %u:%g "$DATA")" -v "$DATA:$DATA" \
      -e SRC="$SRC" -e OUT="$DATA/models/qwen4-35b-a3b-w4" "$IMAGE" scripts/b70/bake.sh 2>&1 | tee "$DATA/bake.log"
    ;;
  install)
    install -d -m 0755 /etc/xenithium
    if [[ ! -s /etc/xenithium/api-key ]]; then
      # the same key llama-sycl uses (LLAMA_API_KEY in /etc/llama/llama.env), so clients need no change
      key=$(sed -n 's/^LLAMA_API_KEY=//p' /etc/llama/llama.env | tail -1)
      [[ -n $key ]] || { echo "no LLAMA_API_KEY in /etc/llama/llama.env: write /etc/xenithium/api-key yourself" >&2; exit 1; }
      ( umask 027; printf '%s\n' "$key" > /etc/xenithium/api-key )
      chown root:1001 /etc/xenithium/api-key
    fi
    install -m 0644 "$REPO/docker/b70/xenithium-qwen4.container" /etc/containers/systemd/
    install -m 0644 "$REPO/docker/b70/xenithium-muse.container" /etc/containers/systemd/
    systemctl daemon-reload
    systemctl status xenithium-qwen4.service --no-pager | head -3 || true
    ;;
  *) sed -n '2,6p' "$0"; exit 1 ;;
esac
