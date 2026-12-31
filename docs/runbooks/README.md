# On-call runbooks

One page per Prometheus alert. These are for the **person** who gets the alert. The agent has its own, shorter guides
in [`agent/runbooks/`](../../agent/runbooks/), which it searches while it investigates.

Every alert rule in [`platform/prometheus/values.yaml`](../../platform/prometheus/values.yaml) carries a
`runbook_url` annotation that points here, and CI fails if an alert has no page (`scripts/ci/check-runbooks.py`).

## How an alert is handled

1. Prometheus fires the alert after its `for:` window (1 to 2 minutes). Alertmanager sends it to the agent.
2. The agent investigates with read-only tools and proposes a fix. **It changes nothing until a person approves.**
3. The on-call person reads the agent's diagnosis and plan in the UI (`http://localhost:8000`, Alerts panel) and
   either approves it, or rejects it and follows the runbook by hand.
4. After any fix, confirm the alert resolves in Grafana. If the fix was made in the cluster and not in git, the
   `demo` Argo CD app shows **OutOfSync**: put the same change in git, or sync to undo it.

Rule of thumb: **use the runbook to check the agent's plan, not the other way round.** If the plan does not match a
cause listed on the page, reject it.

## Common commands

```bash
alias k='kubectl --context kind-agent-lab'
k -n demo get pods -o wide                       # what is running, where, and its state
k -n demo describe pod <pod>                     # events at the bottom say why
k -n demo get events --sort-by=.lastTimestamp | tail -20
k -n demo logs <pod> --previous                  # logs of the last crashed container
k -n argocd get applications                     # is the demo app OutOfSync?
```

## Pages

| Alert | Severity | Page |
|---|---|---|
| PodPending | warning | [PodPending.md](PodPending.md) |
| PodCrashLooping | warning | [PodCrashLooping.md](PodCrashLooping.md) |
| PodImagePullFailing | warning | [PodImagePullFailing.md](PodImagePullFailing.md) |
| PodNotReady | warning | [PodNotReady.md](PodNotReady.md) |
| DeploymentReplicasUnavailable | warning | [DeploymentReplicasUnavailable.md](DeploymentReplicasUnavailable.md) |
| DeploymentScaledToZero | info | [DeploymentScaledToZero.md](DeploymentScaledToZero.md) |
| ServiceNoEndpoints | warning | [ServiceNoEndpoints.md](ServiceNoEndpoints.md) |
| StatefulSetReplicasUnavailable | warning | [StatefulSetReplicasUnavailable.md](StatefulSetReplicasUnavailable.md) |
| DaemonSetNotReady | warning | [DaemonSetNotReady.md](DaemonSetNotReady.md) |
| JobFailed | warning | [JobFailed.md](JobFailed.md) |
| CronJobSuspended | info | [CronJobSuspended.md](CronJobSuspended.md) |

## Known gaps

- **Nothing watches the agent itself.** If the agent pod is down, alerts are sent and lost, and no one is told. The
  first sign is an empty Alerts panel. Check with `k -n ai-agent get pods` and `k -n monitoring logs deploy/prometheus-alertmanager`.
- **Alerts cover only the `demo` namespace.**
- **There is no paging.** Alerts reach the agent's UI and Grafana, not a phone.
