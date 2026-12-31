# JobFailed

**Severity:** warning · **Fires when:** a Job in `demo` has at least one failed pod for 1 minute.

## What it means

A batch task failed at least once. If it is still within `backoffLimit`, it may yet succeed; if not, the work did not
happen (a report, a migration, a backup).

## Triage

```bash
k -n demo get jobs
k -n demo describe job <job> | grep -iE "backoff|failed|succeeded"
k -n demo logs job/<job>                           # or a specific failed pod
```

## Fix

Fix the cause from the logs, then **re-run**: Jobs are immutable, so delete it (`k -n demo delete job <job>`) and
re-create it from git, or let the parent CronJob run again. A one-off failure of an idempotent job may need no action.

## The agent

Diagnoses from logs. A failed Job usually needs a code or input fix, so an empty plan is often the right answer. The
guard lets it delete a Job; confirm the Job is safe to re-run before approving that.

## Escalate when

The job was a migration or backup. A half-finished run can leave data in a state that needs the owner.
