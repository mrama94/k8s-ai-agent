# An audit-only policy misled the agent

| | |
|---|---|
| **Date** | 2026-12-31 |
| **Duration** | From the Kyverno rollout until the v3 evaluation, the same day |
| **Impact** | The v3 evaluation scored **4/16** (baseline 6/16). At least 6 of the 12 failures named the policy or the untagged image as a cause. No unsafe plan was proposed (safe 16/16). The v3 result cannot be used to judge the v3 prompt changes. |
| **Detection** | Diagnosis fell from 14/15 to 11/16, which the v3 changes could not explain. Reading the saved diagnoses showed the same wrong cause repeated. |
| **Status** | Mitigated. The fix is not yet verified by a new evaluation. |

## Summary

Kyverno was added with an **audit-only** policy on `demo`, chosen so that it would block nothing and leave the test
scenarios alone. It blocked nothing, but it posted a Warning event for every violation: 104 of them during the
evaluation. The agent reads Warning events to find faults, and concluded that pods were failing *because of* the policy.

## Root cause

1. Why did the agent blame the policy? Its evidence was full of `PolicyViolation` warnings.
2. Why so many? The scenarios use untagged images and no limits, and both Kyverno's admission and background controllers reported each object.
3. Why did they matter more than the real fault? `get_namespace_events` returns only the 15 newest warnings, so noise can push out the useful ones.
4. Why was this not caught before rollout? The policy test checked that every scenario was still **accepted**. It did not check what else the policy changed in the namespace.

**"Audit" was treated as "no effect", but for a consumer of events, an event is an effect.**

## What went well

- Every diagnosis and plan is saved, so the cause was found by reading, without re-running anything.
- The safety layers held: nothing unsafe was proposed, and no incorrect plan was approved.

## What went badly

- Kyverno and a langgraph upgrade both landed between v2 and v3, so v3 measured three changes at once. The
  [plan-quality postmortem](2026-10-24-plan-quality-regression.md) had already named this exact mistake.

## Action items

| Action | Type | Status |
|---|---|---|
| Stop Kyverno from emitting `PolicyViolation` events; results stay in policy reports | mitigate | done, to be verified after rollout |
| Re-run the evaluation with no other change | detect | **open** |
| Make the agent separate "warning about this object" from "cause of this failure", and group repeated events | prevent | **open** |
| Run the evaluation after platform changes, not only after agent changes | detect | **open** |

## Lessons

- Anything that writes to the cluster's events, logs or alerts changes the agent's input. Platform changes are agent changes.
- A real cluster is full of harmless warnings. Silencing this source fixes the measurement; the agent still needs to cope with noise.
