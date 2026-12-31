#!/usr/bin/env bash
# Checks scripts/ci/set-agent-image.sh, the step that writes a scanned and signed image into the agent's kustomization.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
fail=0
check() { local desc="$1"; shift; if "$@" >/dev/null 2>&1; then echo "ok   $desc"; else echo "FAIL $desc"; fail=1; fi; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
k="$tmp/kustomization.yaml"; cp apps/agent/kustomization.yaml "$k"
set_image=./scripts/ci/set-agent-image.sh
d1="sha256:$(printf '1%.0s' {1..64})"; d2="sha256:$(printf '2%.0s' {1..64})"

check "first run succeeds" "$set_image" "$k" ghcr.io/o/k8s-agent sha-aaaaaaa "$d1"
check "name is written" grep -qx "    newName: ghcr.io/o/k8s-agent" "$k"
check "tag is written" grep -qx "    newTag: sha-aaaaaaa" "$k"
check "digest is added under the tag" bash -c "grep -A1 -x '    newTag: sha-aaaaaaa' '$k' | grep -qx '    digest: $d1'"
check "second run succeeds" "$set_image" "$k" ghcr.io/o/k8s-agent sha-bbbbbbb "$d2"
check "digest is replaced, not duplicated" test "$(grep -c 'digest:' "$k")" = 1
check "new digest is the one kept" grep -q "digest: $d2" "$k"
check "resources are untouched" diff <(sed -n '/^resources:/,/^#/p' apps/agent/kustomization.yaml) <(sed -n '/^resources:/,/^#/p' "$k")
check "a value that is not a digest is refused" bash -c "! '$set_image' '$k' n t latest"
check "a file without newTag is refused" bash -c "echo 'kind: x' > '$tmp/bad.yaml'; ! '$set_image' '$tmp/bad.yaml' n t $d1"
check "wrong argument count exits 2" bash -c "'$set_image' '$k'; test \$? = 2"
exit "$fail"
