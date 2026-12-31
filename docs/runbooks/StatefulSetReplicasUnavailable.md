# StatefulSetReplicasUnavailable

**Severity:** warning · **Fires when:** a StatefulSet in `demo` has fewer ready replicas than desired for 2 minutes.

## What it means

StatefulSet pods start **one at a time, in order** (`-0`, then `-1` ...). If pod `-0` is stuck, the rest never start.

## Triage

```bash
k -n demo get sts <name>
k -n demo get pods -l app=<name> -o wide
k -n demo describe pod <name>-0 | sed -n '/Events:/,$p'
k -n demo get pvc
```

## Common causes and fixes

- **Bad image or config on the pod template:** fix the template, **then delete the stuck pod.** Unlike a Deployment, a
  StatefulSet with the default `OrderedReady` policy does not replace a pod that never became ready, so a template fix
  alone leaves it stuck. (Learned the hard way in eval scenario G4; see the postmortems.)
- **PVC pending:** storage class missing or no capacity.
- **There is no rollback:** `kubectl rollout undo` works on StatefulSets, but the agent's `rollback_deployment` does
  not, by design.

## The agent

The expected plan is two steps: `patch_resource` on the StatefulSet and `delete_pod <name>-0`.
