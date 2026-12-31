# PodPending

**Severity:** warning · **Fires when:** a pod in `demo` has been in phase `Pending` for 1 minute.

## What it means

The scheduler cannot place the pod on any node, or the pod was placed but cannot start its sandbox. Nothing in the pod
runs, so the workload is short at least one replica.

## Triage

```bash
k -n demo describe pod <pod> | sed -n '/Events:/,$p'   # the FailedScheduling message names the reason
k get nodes --show-labels
k describe nodes | grep -A6 "Allocated resources"
```

## Common causes and fixes

| Event says | Cause | Fix |
|---|---|---|
| `didn't match Pod's node affinity/selector` | `nodeSelector` names a label no node has | Fix the selector in the workload, or label the right node (`k label node <node> key=value`) |
| `Insufficient cpu` / `Insufficient memory` | Requests larger than any node's free capacity | Lower the requests, or free capacity |
| `untolerated taint` | Node is tainted, pod has no toleration | Add the toleration, or remove the taint if it was a mistake |
| `persistentvolumeclaim ... not found` / `unbound` | Missing or pending PVC | Create the PVC, or fix its name / storage class |

## The agent

Good at the selector case: it compares the selector with node labels and proposes `label_node` or a patch to the
selector. **Check which side it changes.** Labelling a node to match a typo makes the typo permanent; patching the
workload is usually right. The guard refuses to label the control-plane node.

## Escalate when

Every node is out of capacity (a cluster-size problem, not a pod problem), or the pod is Pending in a namespace other
than `demo` (out of the agent's scope).
