# PodCrashLooping

**Severity:** warning · **Fires when:** a container in `demo` has been waiting with reason `CrashLoopBackOff` for 1 minute.

## What it means

The container starts, exits, and Kubernetes restarts it with a growing delay (up to 5 minutes). The pod is not serving.

## Triage

```bash
k -n demo logs <pod> --previous                      # why the last run exited
k -n demo get pod <pod> -o jsonpath='{.status.containerStatuses[*].lastState.terminated}'; echo
k -n demo describe pod <pod> | grep -iE "reason|exit code|limits|requests"
```

The exit code narrows it down: **137** with reason `OOMKilled` is memory; **1** or another code is the application;
**127** or `exec format error` is a wrong command or image architecture.

## Common causes and fixes

| Sign | Cause | Fix |
|---|---|---|
| `OOMKilled`, exit 137 | Memory limit below what the process needs | Raise the limit with headroom (at least double the observed peak), then find out why it grew |
| Log shows a missing variable or file | Bad config: ConfigMap value, env var, mounted file | Fix the ConfigMap or env, then **restart** the workload (env from a ConfigMap is read only at start) |
| `exec: ... not found`, exit 127 | Wrong `command` / `args` | Fix the command in the workload |
| Exits cleanly right away | Process is not a long-running server | Fix the command, or this should be a Job |
| Failing liveness probe in events | Probe hits the wrong port/path, or too early | Fix the probe; add `initialDelaySeconds` / a startup probe |

## The agent

It reads previous logs and Loki, so it usually finds the cause. **Watch for invented values:** the model has proposed
commands, ports and paths that appear nowhere in the evidence. If a proposed value is not in the logs or the spec,
reject the plan. An empty plan with a clear diagnosis is a correct answer when the fix is in the application code.

## Escalate when

The crash is in the application's own code (stack trace, failed migration). That needs the owning team, not a cluster change.
