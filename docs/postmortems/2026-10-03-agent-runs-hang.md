# Agent runs hang and the UI freezes

| | |
|---|---|
| **Date** | 2026-10-03 to 2026-10-04 |
| **Duration** | About 3 hours from the first report to the last fix, in three rounds |
| **Impact** | Agent runs stuck for minutes or forever. One approved fix had been applied but the UI showed "Applying the fix..." indefinitely. Alert runs queued behind stuck ones. |
| **Detection** | The user: "It seems the fix is applied, but the UI is stuck." No alert existed for the agent itself. |
| **Status** | Closed |

## Summary

Agent runs hung on calls to the local model (Ollama). Three separate faults lined up: the model client had **no
timeout**, **two Ollama servers** were running at once, and the 7B model sometimes entered a **repeat loop** that
generated tokens without stopping. Ollama serves one request at a time, so a single runaway request blocked every
other call. Each fix exposed the next fault. The final fixes were a per-call timeout and retry, exactly one Ollama
server, and a cap on reply length. Later changes moved runs to background jobs and made verification deterministic.

## Timeline (2026-10-03 to 04)

| Event |
|---|
| User reports the UI stuck on "Applying the fix..." after approving. |
| Investigation: the fix **had** been applied (node labelled, pod Running). The run was stuck in the verify step, holding an open connection to Ollama with no response; no checkpoint written for several minutes. Ollama was idle and had unloaded the model. |
| **Fix 1:** 180-second timeout on every model call (`OLLAMA_TIMEOUT`) and one retry. Agent rebuilt; stuck run cleared by the restart. |
| Next test: calls hang again. Found **two Ollama servers**: the macOS menu-bar app had respawned its own server on `127.0.0.1` alongside the one on `0.0.0.0`. |
| **Fix 2:** stopped the menu-bar app; one server only. |
| Next alert run: `ReadTimeout` twice, 3 minutes each. Ollama's log showed one request that had generated **over 35,000 tokens**: the model stuck in a loop. Every other call, including the retry, queued behind it. |
| **Fix 3:** reply cap of 1,500 tokens (`OLLAMA_NUM_PREDICT`); restarted Ollama. The same request then finished in **52 seconds** with the correct plan. |

## Root cause

1. Why did the UI freeze? The run never finished.
2. Why? It waited on a model call that never returned.
3. Why did nothing stop it? The HTTP client had no timeout, so "slow" and "dead" looked the same.
4. Why did calls never return? Ollama processes one request at a time, and one request was generating forever.
5. Why could a request generate forever? Nothing capped the reply length, and small models can loop.

**The system allowed an unbounded wait on an unbounded generation, behind a single shared slot.**

## Contributing factors

- The page waited on one long HTTP request for the whole run, so a dropped port-forward also looked like a freeze.
- The duplicate Ollama server came from a desktop app that silently restarts itself.
- There was no health signal for the agent, so the only detector was a person watching the page.
- Each fault hid the next: fixing the timeout turned a silent hang into a visible timeout, which led to the loop.

## What went well

- The safety design held. The fix that was applied was the approved one, and nothing ran unapproved during the hangs.
- Checkpoints in SQLite made it possible to see exactly which step was stuck.
- Ollama's own log made the runaway request obvious once someone looked.

## What went badly

- The first fix was declared done before the full approve flow was re-run, so the second fault surfaced in the next test.
- The cause of the very first stalled call was never proven. It was most likely the duplicate server, but that is a guess.

## Action items

| Action | Type | Status |
|---|---|---|
| Timeout (180 s) and one retry on every model call | mitigate | done |
| Cap replies at 1,500 tokens | prevent | done |
| `lab up` starts exactly one Ollama and refuses to run if the menu-bar app is open | prevent | done |
| Run the graph as a background job; the page polls `/api/status` instead of holding a request open | mitigate | done |
| Verify fixes with deterministic code polling the cluster for up to 90 s, not with the model | prevent | done |
| Alert when the agent is down or a run is stuck longer than N minutes | detect | **open** |
| Queue alert runs so a burst cannot starve chat (one model slot) | mitigate | **open** |

## Lessons

- **Every network call needs a timeout**, and every generative call needs a length cap. "It usually answers" is not a bound.
- A single-slot backend turns one bad request into a full outage; treat it like a lock.
- After a fix, re-run the **whole** user journey, not just the step that broke.
