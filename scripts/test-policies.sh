#!/usr/bin/env bash
# Proves the Kyverno policies in platform/policies block what they should and nothing else, on a running cluster.
# Every request is a server-side dry run: admission really decides, but nothing is created or changed.
#   ./scripts/test-policies.sh            (KUBE_CONTEXT picks another cluster; default kind-agent-lab)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
CTX="${KUBE_CONTEXT:-kind-${LAB_CLUSTER:-agent-lab}}"
k() { kubectl --context "$CTX" "$@"; }
k get validatingpolicies,imagevalidatingpolicies >/dev/null || { echo "Kyverno is not reachable on $CTX"; exit 2; }
fail=0
# An image of ours from before signing existed (October 2026). It is real and pullable, so only the signature is missing.
UNSIGNED=ghcr.io/mrama94/k8s-agent:sha-3773fd1@sha256:4d68ef9cf18eaf2827fbb9fb411aa5d10a313b9b78537ac7cef79314439b3792

agent() { kubectl kustomize apps/agent | python3 -c '
import re, sys
docs = [d for d in sys.stdin.read().split("\n---\n") if re.search(r"^kind: Deployment$", d, re.M)]
print(docs[0])'; }
expect() { # allow | "text of the refusal", description, manifest on stdin
  local want="$1" desc="$2" out rc
  out=$(k create --dry-run=server -f - 2>&1); rc=$?
  # The same name may already exist on a live cluster; reaching that error means admission let the object through.
  grep -q AlreadyExists <<<"$out" && rc=0
  if [ "$want" = allow ] && [ "$rc" -eq 0 ]; then echo "ok   allowed: $desc"
  elif [ "$want" != allow ] && [ "$rc" -ne 0 ] && grep -qF "$want" <<<"$out"; then echo "ok   refused: $desc"
  else echo "FAIL $desc (wanted: $want)"; sed 's/^/       /' <<<"$out" | cut -c1-600; fail=1; fi
}
rename() { sed 's/^  name: k8s-agent$/  name: policy-test/'; }
pod() { # namespace, extra pod spec, extra container fields
  printf '{"apiVersion":"v1","kind":"Pod","metadata":{"name":"policy-test","namespace":"%s"},"spec":{%s"containers":[{"name":"c","image":"nginx:1.27-alpine"%s}]}}' "$1" "$2" "$3"; }

echo "== ai-agent"
agent | rename | expect allow "the agent exactly as git deploys it (signed)"
agent | rename | sed -E "s|image: ghcr.io/.*|image: $UNSIGNED|" | expect "is not signed by this repository" "our own image by digest, but unsigned"
agent | rename | sed -E "s|(image: ghcr.io/.*)@sha256.*|\1|" | expect "does not have a digest" "the signed image by tag only"
agent | rename | sed -E "s|image: ghcr.io/.*|image: nginx:1.27-alpine|" | expect "Only this repository's own agent image" "someone else's image"
agent | rename | sed -E '/^          limits:$/,/^            memory:/d' | expect "needs a memory limit" "the agent without a memory limit"

echo "== demo: host access is refused"
pod demo "" "" | expect allow "an ordinary pod without limits (reported, not blocked)"
pod demo "" ',"securityContext":{"privileged":true}' | expect "Privileged containers are not allowed" "privileged container"
pod demo '"hostNetwork":true,' "" | expect "network, process or IPC namespace" "hostNetwork"
pod demo '"volumes":[{"name":"h","hostPath":{"path":"/"}}],' "" | expect "hostPath volumes are not allowed" "hostPath volume"
kubectl create deployment policy-test -n demo --image=nginx:1.27 --dry-run=client -o json \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); d["spec"]["template"]["spec"]["containers"][0]["securityContext"]={"privileged":True}; print(json.dumps(d))' \
  | expect "Privileged containers are not allowed" "a Deployment whose pods would be privileged"

echo "== demo: every scenario fixture still applies"
for f in demo/base/storefront.yaml demo/scenarios/*.yaml; do expect allow "$f" < "$f"; done
exit "$fail"
