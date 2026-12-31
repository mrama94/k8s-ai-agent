# ServiceNoEndpoints

**Severity:** warning · **Fires when:** a Service in `demo` has had no ready endpoints for 2 minutes.

## What it means

Traffic to the Service fails (connection refused or timeout) even if pods are running. Either the Service's selector
matches no pod, or it matches pods that are not ready.

## Triage

```bash
k -n demo get svc <svc> -o jsonpath='{.spec.selector}'; echo
k -n demo get pods --show-labels
k -n demo get endpointslices -l kubernetes.io/service-name=<svc>
```

Compare the selector with the pod labels **character by character**: typos like `app: storefrnt` are the common case.

## Common causes and fixes

| Sign | Cause | Fix |
|---|---|---|
| Selector matches no pod labels | Typo in the Service selector or in the pod template labels | Fix the side that is wrong, normally the Service |
| Pods match but are not Ready | Readiness probe failing | See [PodNotReady](PodNotReady.md) |
| Selector matches, pods ready, still nothing | `targetPort` is not a port the container listens on | Fix `targetPort` |

## The agent

Strong on selector typos: it lists the labels and proposes a patch to the Service selector. Confirm that the patch
changes the **Service**, not the Deployment's pod labels. A Deployment's selector is immutable, so a patch to its pod
labels is either rejected or leaves the pods outside the Deployment's own selector.
