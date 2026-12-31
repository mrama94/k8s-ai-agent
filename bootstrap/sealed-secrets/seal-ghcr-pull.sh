#!/usr/bin/env bash
# Seals the credential the cluster uses to pull the private agent image from ghcr.io.
# Create a classic GitHub token with ONLY the read:packages scope, save it (one line, nothing else) to the file below,
# then run this script and commit the output. The token itself is never printed or committed.
#   ./seal-ghcr-pull.sh [github-username]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TOKEN_FILE="${GHCR_TOKEN_FILE:-$HOME/.config/k8s-agent-lab/ghcr-read-token}"
USER_NAME="${1:-mrama94}"
# namespace -> file. A sealed file only decrypts in its own namespace, so each user of the credential gets its own:
# ai-agent pulls the image with it, and kyverno reads the image's signature with it.
TARGETS="ai-agent=$ROOT/apps/agent/ghcr-pull.sealedsecret.yaml kyverno=$ROOT/platform/policies/ghcr-pull.sealedsecret.yaml"
ONLY="${SEAL_ONLY:-}"         # set to one namespace to seal only that file
[ -s "$TOKEN_FILE" ] || { echo "token file not found or empty: $TOKEN_FILE"; exit 1; }
command -v kubeseal >/dev/null || { echo "install kubeseal first: brew install kubeseal"; exit 1; }
# SEAL_CERT=<public certificate file> seals without a running cluster.
if [ -n "${SEAL_CERT:-}" ]; then SEAL=(--cert "$SEAL_CERT")
else SEAL=(--controller-name sealed-secrets-controller --controller-namespace sealed-secrets); fi
for target in $TARGETS; do
  NS="${target%%=*}"; OUT="${target#*=}"
  [ -z "$ONLY" ] || [ "$ONLY" = "$NS" ] || continue
  python3 - "$TOKEN_FILE" "$USER_NAME" "$NS" <<'PY' | kubeseal --format yaml "${SEAL[@]}" > "$OUT.tmp"
import base64, json, sys
token = open(sys.argv[1]).read().strip()
user = sys.argv[2]
auth = base64.b64encode(f"{user}:{token}".encode()).decode()
cfg = {"auths": {"ghcr.io": {"username": user, "password": token, "auth": auth}}}
print(json.dumps({"apiVersion": "v1", "kind": "Secret",
                  "metadata": {"name": "ghcr-pull", "namespace": sys.argv[3]},
                  "type": "kubernetes.io/dockerconfigjson",
                  "data": {".dockerconfigjson": base64.b64encode(json.dumps(cfg).encode()).decode()}}))
PY
  mv "$OUT.tmp" "$OUT"
  echo "sealed the image pull secret for $NS -> $OUT"
done
