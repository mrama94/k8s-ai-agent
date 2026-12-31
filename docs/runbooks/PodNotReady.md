# PodNotReady

**Severity:** warning · **Fires when:** a pod in `demo` is `Running` but not `Ready` for 2 minutes.

## What it means

The container runs, but its readiness probe fails, so the pod is removed from its Service's endpoints. It receives no
traffic. If every replica is affected, the Service has no endpoints and `ServiceNoEndpoints` fires too.

## Triage

```bash
k -n demo describe pod <pod> | grep -iE "readiness|unhealthy"
k -n demo get pod <pod> -o jsonpath='{.spec.containers[*].readinessProbe}'; echo
k -n demo get pod <pod> -o jsonpath='{.spec.containers[*].ports}'; echo
k -n demo logs <pod> | tail -30
```

## Common causes and fixes

| Sign | Cause | Fix |
|---|---|---|
| Probe port or path differs from what the app serves | Probe misconfigured | Fix the probe to the port/path the container actually exposes |
| `connection refused` while the app is still starting | Probe starts too early | Add `initialDelaySeconds` or a startup probe |
| Only one replica of several is not ready | That pod is bad (stuck process, bad node) | Delete that pod; the controller replaces it |
| App logs show a dependency down | Dependency (database, API) unavailable | Fix the dependency, not this pod |

## The agent

Now sees probes, ports and env in its tool output; before that it guessed probe values. **Check the proposed probe
port and path against the container's declared ports.** If only some replicas fail, `delete_pod` on those is the
expected plan.
