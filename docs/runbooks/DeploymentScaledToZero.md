# DeploymentScaledToZero

**Severity:** info · **Fires when:** a Deployment in `demo` has `spec.replicas: 0` for 1 minute.

## What it means

Someone or something set the workload to zero replicas. That may be deliberate (maintenance, cost) or a mistake.

## Triage

```bash
k -n demo get deploy <name> -o jsonpath='{.spec.replicas}'; echo
k -n argocd get application demo -o jsonpath='{.status.sync.status}'; echo   # OutOfSync = differs from git
git log -p -- demo/base/ | grep -n "replicas" | head                          # what git says it should be
```

## Fix

If it was not deliberate, scale it back to the count in git (`k -n demo scale deploy/<name> --replicas=<n>`) or sync
the `demo` app in Argo CD, which restores the git value.

## The agent

Proposes `scale_deployment`; the guard allows 1 to 5 replicas. **Confirm with whoever owns the workload first.** A
scale-to-zero is often intentional, and an agent "fixing" it is a classic automation surprise.
