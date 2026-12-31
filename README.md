# Local Kubernetes troubleshooting agent

An AI agent that investigates Kubernetes problems, proposes a fix, and waits for your approval before changing anything.
Runs entirely on one Mac: Ollama (qwen2.5:7b), a kind cluster, and a Prometheus, Grafana and Loki monitoring stack.

| Read | For |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | How it works, in plain terms, with the [architecture diagram](docs/architecture-diagram.svg) |
| [RUNNING.md](RUNNING.md) | Start, expose, stop, troubleshoot |
| [TESTING.md](TESTING.md) | Test scenarios with commands, expected behaviour, expected fix and clean-up |
| [docs/runbooks/](docs/runbooks/README.md) | On-call runbooks, one per alert (linked from each alert's `runbook_url`) |
| [docs/postmortems/](docs/postmortems/README.md) | Blameless postmortems of what went wrong while building this |
| [docs/SUPPLY-CHAIN.md](docs/SUPPLY-CHAIN.md) | How the agent image is scanned, signed, pinned and deployed by digest |

![Architecture diagram](docs/architecture-diagram.svg)

## Layout

```
agent/            the agent's source code and Dockerfile
apps/agent/       Kustomize app for the agent (the image is set in kustomization.yaml)
platform/         Argo CD Applications (platform/apps) and Helm values for Prometheus, Loki, Alloy, Grafana; the Grafana dashboard
platform/policies/ Kyverno admission policies (test them with scripts/test-policies.sh)
demo/base/        the demo namespace and a healthy workload (storefront) that git owns
demo/scenarios/   broken workloads, applied by hand for one test
bootstrap/        kind config, bootstrap.sh, Argo CD values, project and root app, Sealed Secrets helpers
scripts/          port-forward helpers; scripts/ci/ holds the checks CI runs
.github/workflows/ CI: checks every change; builds, scans, signs and publishes the agent image
docs/             runbooks, postmortems, supply chain, code walkthrough, diagram
```

## Checks

Every pull request and push to `main` runs `.github/workflows/ci.yml`: unit tests, lint (YAML, shell, Python), a scan that rejects
plain Secrets, keys and tokens, schema validation of every manifest and Helm chart, a check that every alert has a runbook, and a Docker build
that must pass a Trivy vulnerability scan. The same scripts run
locally: `PYTHON=<python with the agent requirements> ./scripts/ci/run-all.sh` (see RUNNING.md).

## Quick start

```bash
./lab up          # cluster, Argo CD, monitoring, agent, Ollama and the port-forwards (2 to 5 minutes)
./lab status      # what is running, and any drift from git
./lab stop        # pause (history is kept); ./lab start resumes
./lab down        # destroy the cluster and stop Ollama (asks first); ./lab up brings it all back
./lab link        # optional: type `lab` from anywhere
```

Then open http://localhost:8000. `./lab doctor` checks that everything a rebuild needs is in place. Details in RUNNING.md.

## License

[Apache License 2.0](LICENSE). The components this lab installs (Kubernetes, Argo CD, Prometheus, Grafana, Loki,
Ollama, the Qwen model and others) are all open source under their own licenses; none is redistributed in this repo.
