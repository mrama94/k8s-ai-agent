# PodImagePullFailing

**Severity:** warning · **Fires when:** a container in `demo` has been waiting with reason `ErrImagePull` or `ImagePullBackOff` for 1 minute.

## What it means

The node cannot download the image. New pods never start; during a rollout the old pods usually keep serving, so this is
often a stalled rollout rather than an outage.

## Triage

```bash
k -n demo describe pod <pod> | grep -A3 -i "failed to pull"
k -n demo rollout history deploy/<name>
k -n demo get deploy <name> -o jsonpath='{.spec.template.spec.containers[*].image}'; echo
```

## Common causes and fixes

| Message | Cause | Fix |
|---|---|---|
| `not found` / `manifest unknown` | Tag does not exist (typo, never pushed) | **Roll back** (`k -n demo rollout undo deploy/<name>`) or set a tag that exists |
| `unauthorized` / `denied` | Private registry, missing or expired pull secret | Fix `imagePullSecrets` (here: re-run `bootstrap/sealed-secrets/seal-ghcr-pull.sh`) |
| `no match for platform` | Image not built for the node's architecture (arm64 here) | Use a multi-arch image |
| Timeout | Registry or network down | Wait or mirror; nothing to change in the workload |

## The agent

Prefers `rollback_deployment`, which is right for a Deployment with a good previous revision. **For a StatefulSet** it
must patch the image **and** delete the stuck pod: a StatefulSet does not replace a pod that never became ready.
Rollback works only on Deployments, and the guard says so.

## Escalate when

The pull secret has expired (it is a personal token with a fixed lifetime) or the registry itself is down.
