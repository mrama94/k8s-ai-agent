#!/usr/bin/env bash
# Rewrite the agent image in a kustomization: newName, newTag and digest (the digest line is added if missing).
# Used by .github/workflows/agent-image.yml after a scanned and signed build. Works with GNU and BSD tools.
# Usage: set-agent-image.sh <kustomization.yaml> <image name> <tag> <sha256:digest>
set -euo pipefail
[ "$#" -eq 4 ] || { echo "usage: $0 <kustomization.yaml> <name> <tag> <sha256:digest>" >&2; exit 2; }
file=$1 name=$2 tag=$3 digest=$4
[[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "not a sha256 digest: $digest" >&2; exit 2; }
grep -q '^ *newTag: ' "$file" || { echo "no newTag line in $file" >&2; exit 1; }
tmp=$(mktemp)
awk -v name="$name" -v tag="$tag" -v digest="$digest" '
  /^ *digest: / { next }
  /^ *newName: / { sub(/newName: .*/, "newName: " name) }
  /^ *newTag: /  { indent = $0; sub(/[^ ].*/, "", indent); sub(/newTag: .*/, "newTag: " tag); print; print indent "digest: " digest; next }
  { print }
' "$file" > "$tmp"
mv "$tmp" "$file"
