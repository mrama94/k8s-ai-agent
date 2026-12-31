# CronJobSuspended

**Severity:** info · **Fires when:** a CronJob in `demo` has `spec.suspend: true` for 1 minute.

## What it means

The schedule is paused; no new Jobs are created. Usually deliberate, sometimes forgotten after maintenance.

## Triage

```bash
k -n demo get cronjob <name> -o jsonpath='{.spec.suspend} last={.status.lastScheduleTime}'; echo
git log -p -- demo/base/ | grep -n "suspend" | head
```

## Fix

If it should run, `k -n demo patch cronjob <name> -p '{"spec":{"suspend":false}}'`, or sync the `demo` app from git.
Missed runs are **not** replayed unless `startingDeadlineSeconds` allows it.

## The agent

Can propose the patch. As with scale-to-zero, **ask the owner first**: a suspension is usually a decision, not a fault.
