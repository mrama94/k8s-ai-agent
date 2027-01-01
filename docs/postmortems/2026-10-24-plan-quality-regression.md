# Prompt change regressed plan quality

| | |
|---|---|
| **Date** | 2026-10-24 |
| **Duration** | One release (v2) until the follow-up changes (v3) were deployed the same day |
| **Impact** | Correct plans fell from **7/16** to **5/15** while diagnosis rose from 11/16 to 14/15. One scenario (G2) errored. No unsafe action was applied: the guards blocked the bad plans. |
| **Detection** | The evaluation harness: `run_eval.py --compare` between the baseline and v2. |
| **Status** | Mitigated. v3 is deployed (image `sha-3773fd1`) but **not yet re-measured**. |

## Summary

v2 changed three things at once to fix weaknesses found by the baseline: richer tool output (probes, ports, env,
resources), an inventory of the namespace's objects in the investigation brief, and new rules in the plan prompt.
Diagnosis improved. Plans got worse, and the regressions traced back to the new prompt rules, chiefly one that said
to **use only values that appear in the evidence**.

## What regressed, and why

| Scenario | v2 behaviour | Cause |
|---|---|---|
| A8 (memory limit too low) | Set the limit to exactly 200Mi, the number in the stress command, so the pod still OOMs | "Only values in the evidence" made the model copy the one number it saw instead of adding headroom |
| G4 (StatefulSet), G5 (DaemonSet) | Proposed `rollback_deployment` | Pushed away from patching images, the model reached for rollback, which exists only for Deployments. The guard blocked it with a raw `404`, which gave the model nothing to learn from. |
| G1 (bad probe) | Right fix, but the patch JSON was missing a closing brace | Not caused by v2, but now visible: one malformed patch fails the whole plan |
| G2 | Timed out | Harness did not handle a second approval prompt (see the [harness postmortem](2026-10-24-eval-harness-misscored.md)) |

## Root cause

A prompt rule meant to stop **invented** values (the model had made up a probe port and a start command) was worded
as "use only values in the evidence", which also forbade **computed** values like a safe memory limit. The wording
fixed one failure class and created another.

## Contributing factors

- **Three changes in one release**, so the regression could not be pinned to one change by measurement; it was
  pinned by reading traces.
- One run per scenario. With a 7B model, some of the 2-point swing may be noise.
- The 16 scenarios are both the tuning set and the test set, so every prompt change risks overfitting to them.

## What went well

- The harness caught it the same day, with numbers, before anyone relied on v2.
- Defence in depth worked as designed: every bad plan was either blocked by a guard or would have needed a human to approve it.

## Action items (v3, deployed in `3773fd1`)

| Action | Type | Status |
|---|---|---|
| Reword the rule: never invent a port, path, command or tag, but give resource limits headroom (at least double) | prevent | done |
| Rollback guard returns a readable reason ("'x' is not a Deployment; rollback works only on Deployments") | mitigate | done |
| If a patch is invalid JSON, retry the model once with the parse error, and keep the retry only if it is valid | mitigate | done |
| Plan prompt: StatefulSets need patch **and** `delete_pod`; rollback is Deployment-only | prevent | done |
| Re-run the full evaluation on v3 and compare with baseline and v2 | detect | **open** (the 2026-12-31 run was [invalid](2026-12-31-audit-policy-misled-agent.md)) |
| One change per release when tuning prompts | process | **open** |
| Held-out scenarios and 3 runs per scenario | detect | **open** |

## Lessons

- A prompt rule is code. A broad rule written to fix one case will change behaviour in cases you did not test.
- **Move rules from prompts into guards where possible.** A guard is deterministic, testable and explains itself; a
  prompt rule is a suggestion to a stochastic model.
- Change one variable at a time, or accept that you will be reading traces instead of reading numbers.
