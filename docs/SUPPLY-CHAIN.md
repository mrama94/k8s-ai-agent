# Supply chain: how the agent image is built, checked and trusted

The cluster runs exactly one image built from this repository: the agent. This page says what happens to it between a
commit and a running pod, and how to check that for yourself. Every tool used is open source.

## The path from commit to pod

```
push to main (agent/**)
  -> unit tests                       an image is never built from failing code
  -> build linux/arm64, push to GHCR  tagged sha-<commit>
  -> Trivy scan                       fails on any fixable CRITICAL vulnerability; HIGH is reported
  -> Syft SBOM (SPDX JSON)            saved as a workflow artifact and attached to the image
  -> cosign keyless signature         + SBOM attestation, bound to this repo's workflow via GitHub OIDC
  -> commit tag AND digest to git     apps/agent/kustomization.yaml
  -> Argo CD rolls out by digest      the pod runs the exact bytes that were scanned and signed
```

If the scan fails, the tag is never committed, so Argo CD never deploys that image. Pull requests run the same Trivy
gate on an amd64 build (`ci.yml`, job `image`), so a vulnerable dependency is caught before merge.

## Pinning

| What | Pinned by | Updated by |
|---|---|---|
| GitHub Actions | full commit SHA (with the version in a comment) | Dependabot, weekly, grouped |
| Agent base image | digest (`agent/Dockerfile`) | Dependabot, weekly |
| Python packages | exact versions (`requirements.txt`, full tree in `constraints.txt`) | Dependabot, weekly (transitive pins in `constraints.txt` may need a hand bump; the Trivy gate catches vulnerable ones) |
| Trivy and Syft | image digest in the workflows | by hand |
| Deployed agent | digest in `apps/agent/kustomization.yaml` | CI, after a passing build |

Tags can be moved by whoever controls a repository; a SHA or digest cannot. This is what protects against a hijacked
action tag, which has happened to widely used actions.

## Exceptions

A vulnerability that cannot be fixed yet, or does not affect the agent, goes in [`.trivyignore`](../.trivyignore) with
a reason and a review date. An empty file means no exceptions.

## Verify it yourself

The image package is private, so log in first (`docker login ghcr.io` with a token that has `read:packages`).
Take the digest from `apps/agent/kustomization.yaml`.

```bash
IMG=ghcr.io/mrama94/k8s-agent@sha256:<digest>
ID='^https://github.com/mrama94/k8s-ai-agent/.github/workflows/agent-image.yml@refs/heads/main$'
ISSUER=https://token.actions.githubusercontent.com

# Was this image signed by this repository's workflow on main?
cosign verify "$IMG" --certificate-identity-regexp "$ID" --certificate-oidc-issuer "$ISSUER"

# Fetch and inspect its SBOM
cosign verify-attestation "$IMG" --type spdxjson \
  --certificate-identity-regexp "$ID" --certificate-oidc-issuer "$ISSUER" \
  | jq -r '.payload' | base64 -d | jq '.predicate.packages | length'

# Scan it yourself
trivy image --platform linux/arm64 --severity CRITICAL,HIGH "$IMG"
```

## Enforced in the cluster

Signing only matters if something checks it. Kyverno refuses any pod in `ai-agent` unless cosign proves that the
`agent-image.yml` workflow on `main` signed its image ([verify-agent-image.yaml](../platform/policies/verify-agent-image.yaml)).
Prove it with `./scripts/test-policies.sh`, which offers the cluster the signed image, an unsigned one and a foreign one.

What this costs: creating an agent pod now depends on Kyverno, ghcr.io and Sigstore being reachable (`failurePolicy: Fail`).
A pod that is already running is not affected.

## Not done yet

- **A brand-new cluster has a short gap.** Argo CD installs the agent and Kyverno at the same time, so the first agent
  pod may start before the policy exists. Every later pod is checked.

- **No SLSA provenance verification.** BuildKit attaches minimal provenance, but nothing checks it.
- **Images already running are not re-scanned** when new CVEs are published. A scheduled scan of the deployed digest
  would close that gap.
