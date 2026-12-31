#!/usr/bin/env python3
"""Every Prometheus alert must have an on-call runbook page, and its runbook_url must point at that page.

Fails if an alert has no runbook_url, if the URL does not end in docs/runbooks/<alertname>.md, if that file is missing,
or if a page exists for an alert that no longer exists. Needs PyYAML.
"""
import pathlib
import sys

import yaml

ROOT = pathlib.Path(__file__).resolve().parents[2]
VALUES = ROOT / "platform/prometheus/values.yaml"
RUNBOOKS = ROOT / "docs/runbooks"

rules = yaml.safe_load(VALUES.read_text())["serverFiles"]["alerting_rules.yml"]["groups"]
alerts = {r["alert"]: r.get("annotations", {}) for g in rules for r in g["rules"] if "alert" in r}
errors = []
for name, notes in sorted(alerts.items()):
    url = notes.get("runbook_url", "")
    if not url.endswith(f"/docs/runbooks/{name}.md"):
        errors.append(f"{name}: runbook_url is {url!r}, expected it to end in /docs/runbooks/{name}.md")
    if not (RUNBOOKS / f"{name}.md").is_file():
        errors.append(f"{name}: docs/runbooks/{name}.md does not exist")
for page in sorted(RUNBOOKS.glob("*.md")):
    if page.name != "README.md" and page.stem not in alerts:
        errors.append(f"docs/runbooks/{page.name}: no alert named {page.stem}")
    elif page.name != "README.md" and f"({page.name})" not in (RUNBOOKS / "README.md").read_text():
        errors.append(f"docs/runbooks/{page.name}: not listed in docs/runbooks/README.md")

for e in errors:
    print("FAIL", e)
print(f"{len(alerts)} alerts checked, {len(errors)} problem(s)")
sys.exit(1 if errors else 0)
