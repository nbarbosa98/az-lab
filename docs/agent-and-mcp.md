# Azure agent and MCP server

## Role

The agent (with the Azure MCP server) is a **reviewer and troubleshooter**, not the
builder. You learn by writing the Terraform; the agent explains, checks and debugs.

Good uses:
- Explain a `terraform plan` or an Azure error message.
- Inspect live resources and compare them with the code (drift).
- Run KQL against Log Analytics during the phase 4 drills.
- Prototype something in the sandbox before you write it in Terraform.
- Open a pull request with a suggested change. It never merges, and never approves the
  `lab` environment.

## Access

| Scope | Role |
| --- | --- |
| Subscription | Reader |
| `rg-sandbox-sdc-01` | Contributor |

Set the agent identity's object ID as the GitHub variable `AGENT_PRINCIPAL_ID`;
`00-guardrails` then creates both assignments.

**Important:** if the MCP server runs with your own `az login`, it acts with *your*
rights (likely Owner), and these limits do not apply. Give it its own identity: a service
principal with a certificate, or a managed identity if the agent runs in Azure. Store its
credential only where the agent runs, never in this repo.

## Rules for the agent

1. Read anything; write only in `rg-sandbox-sdc-01`.
2. Anything worth keeping becomes a Terraform change in a pull request.
3. Tag sandbox resources with `managed-by = agent`, and delete them at the end of a session.
4. Never create resources outside `swedencentral`, or VM sizes outside the allowed list
   (Azure Policy blocks this anyway).
5. Never write secrets, keys, emails or tenant details into the repo.
