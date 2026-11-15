# az-lab
Azure lab infrastructure

This repository holds the lab's infrastructure code and the documentation of the lab's
Azure and Microsoft 365 design.

This is a Azure lab infrastructure created to simulate an IT multi-team envrionment where IT Ops manages the subscription as an owner.

Team structure:
- IT Operations (itops) - Platform admin team
- Artificial Intelligence (ai)
- Software Engineering (swe)
- Security (sec)
- DevOps (devops)
- Multi team (common): [shared resources]

Azure RBAC table:
| Team   | Subscription | Shared      | Own Resource Group | Other Teams |
| ------ | ------------ | ------      | ------------------ | ----------- |
| IT Ops | owner        | owner       | owner              | owner       |
| AI     | reader       | contributor | owner              | reader      |
| SWE    | reader       | contributor | owner              | reader      |
| DevOps | contributor  | contributor | owner              | contributor |
| Sec    | contributor  | contributor | owner              | contributor |


Tagging:
- team (team)
- envrionment (env)
- project (proj)

## How the docs are produced

An automated cloud administration team (Claude Code skills that use Azure and Microsoft 365
MCP servers) does the work in the lab. At the end of every run it opens one pull request
here that:

- updates the affected pages under `docs/`, and
- adds one run record under `runs/`.

Docs change only through those pull requests. The rules are in [docs/README.md](docs/README.md).

## Link map

| Path | What it holds |
| --- | --- |
| [infra/](infra/README.md) | Bicep code for the lab infrastructure |
| [docs/README.md](docs/README.md) | Documentation conventions |
| [docs/azure/](docs/azure/README.md) | Azure: overall design and landing zone target |
| [docs/m365/](docs/m365/README.md) | Microsoft 365: one overall design per platform |
| [runs/](runs/README.md) | Run records, one per run, and the template |
| [.github/pull_request_template.md](.github/pull_request_template.md) | Checklist for a run pull request |
