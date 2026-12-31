# DeploymentReplicasUnavailable

**Severity:** warning · **Fires when:** a Deployment in `demo` has fewer available replicas than desired for 2 minutes.

## What it means

Capacity is reduced. This is a **symptom** alert: one of the pod alerts (Pending, CrashLooping, ImagePullFailing,
NotReady) usually fires for the same pods and names the cause. Start there.

## Triage

```bash
k -n demo get deploy <name>
k -n demo rollout status deploy/<name> --timeout=5s
k -n demo get pods -l app=<name>               # selector may differ; see the Deployment's spec.selector
k -n demo get rs -l app=<name>                 # two ReplicaSets with pods = a rollout in progress or stuck
```

## Common causes and fixes

- **A stuck rollout** (new ReplicaSet's pods failing): roll back with `k -n demo rollout undo deploy/<name>`, then fix
  the change that broke it.
- **Pods failing for one of the pod-level reasons:** follow that alert's page.
- **ResourceQuota or LimitRange rejecting pods:** `k -n demo get events | grep -i quota`.

## The agent

The same investigation as the pod alerts. If several alerts fire for one incident, the agent runs one investigation at a
time; read the first proposal before approving later ones, since one fix often clears them all.
