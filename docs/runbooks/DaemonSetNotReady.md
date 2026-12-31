# DaemonSetNotReady

**Severity:** warning · **Fires when:** a DaemonSet in `demo` has fewer ready pods than nodes it should run on, for 2 minutes.

## What it means

The per-node agent (log shipper, monitor) is missing or broken on at least one node, so that node's data is missing.

## Triage

```bash
k -n demo get ds <name>
k -n demo get pods -l app=<name> -o wide        # which node is missing a ready pod
k -n demo describe pod <pod> | sed -n '/Events:/,$p'
```

## Common causes and fixes

- **Image or config problem on every node:** fix the template; the DaemonSet rolls pods node by node.
- **Only one node affected:** node-specific (taint, disk, resources). Check `k describe node <node>`.
- **Resource limits too low for a busy node:** raise them with headroom.

## The agent

Like StatefulSets, a DaemonSet cannot be rolled back with `rollback_deployment`; the plan should patch the DaemonSet.
