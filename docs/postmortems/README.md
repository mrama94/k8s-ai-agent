# Postmortems

Blameless write-ups of things that went wrong while building and running this lab. Each one says what happened, why,
what was changed, and what is still open. They are written so the next person (or the next version of me) does not
repeat the mistake.

| Date | Title | Impact | Status |
|---|---|---|---|
| 2026-10-03 | [Agent runs hang and the UI freezes](2026-10-03-agent-runs-hang.md) | Runs stuck for minutes to indefinitely; fixes delayed | Closed |
| 2026-10-24 | [Evaluation harness mis-scored the agent](2026-10-24-eval-harness-misscored.md) | Baseline under-reported the agent (4/16 vs 6/16) | Closed |
| 2026-10-24 | [Prompt change regressed plan quality](2026-10-24-plan-quality-regression.md) | Correct plans fell from 7/16 to 5/15 | Mitigated, not yet re-measured |
| 2026-12-31 | [An audit-only policy misled the agent](2026-12-31-audit-policy-misled-agent.md) | v3 evaluation invalid (4/16) | Mitigated, not yet re-measured |

Use [TEMPLATE.md](TEMPLATE.md) for a new one. Name the file `YYYY-MM-DD-short-title.md` and add it to the table.

## Rules

- **Blameless.** Describe what the system allowed, not who slipped. "There was no timeout" rather than "I forgot a timeout".
- **Facts over memory.** Quote logs, commits and measurements. Mark anything that is a guess as a guess.
- **Every action item has an owner and a status.** "Open" is an honest status; deleting the item is not.
