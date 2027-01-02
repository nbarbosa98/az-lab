# Azure agent and MCP servers

The lab is built and run through Claude Code with the **azure-orchestrator** and the
**azure-\*** MCP servers from [claude-ecosystem](https://github.com/nbarbosa98/claude-ecosystem).
Lasting infrastructure is still Terraform: the agent writes it and opens the pull request,
CI plans it, and you approve the apply. The MCP servers are how the agent sees the
subscription, and how it prototypes in the sandbox.

## Setup (once per machine)

The full order, from cloud prerequisites to the first build, with a done-when check per step:
[lab readiness checklist](https://github.com/nbarbosa98/claude-ecosystem/blob/main/docs/general/lab-readiness.md).

You need: Claude Code, Node.js 22, Terraform `1.17.x`, Azure CLI, `gh`, a browser and an OS
secret store (macOS Keychain, Windows, or `secret-tool` on Linux). Run it on your own machine,
not in a cloud container: approvals open in your browser and the servers' certificates are
sealed in your secret store.

1. **Clone and open:** `gh repo clone nbarbosa98/az-lab`, `cd az-lab`, `claude`.
2. **Trust the folder.** `.claude/settings.json` adds the `claude-agents` marketplace and enables
   the nine Azure plugins, so Claude Code offers to install them. If it does not:
   `/plugin marketplace add nbarbosa98/claude-ecosystem`, then install each plugin listed
   under `enabledPlugins` with `/plugin install <name>@claude-agents`. Restart Claude Code.
3. **Sign in as yourself:** `az login --tenant <tenant-id>` in a terminal. You need Owner on
   the lab subscription (setup creates custom roles and role assignments).
4. **Run `/azure-setup`.** It reads the preset in [`.claude/lab.json`](../.claude/lab.json)
   and asks only for the lab subscription and the alert email addresses. Approve on the
   local page by typing the tenant name.
5. **Check:** run stage 1 of the [smoke test](agent-smoke-test.md).

The preset (change any of it at the question in step 4):

| Server | Mode | Why |
| --- | --- | --- |
| `azure-resources` | read and write, 21 resource types | Inventory through Resource Graph; sandbox prototypes |
| `azure-stacks` | read | Deployments are Terraform, not ARM stacks |
| `azure-rbac` | read | Access is Terraform (`01-identity`) |
| `azure-governance` | read | Policy is Terraform (`00`, `06`); compliance reads |
| `azure-cost` | read | The budget is Terraform (`00-guardrails`); cost and forecast reads |
| `azure-security` | read | Defender for Cloud status; turning plans on costs money |

## What each part can do

| Part | Identity | Rights |
| --- | --- | --- |
| Specialists (subagents) | Through the servers' read tools only | Read, and build plans that change nothing |
| Each `azure-*` server | Its own service principal with a certificate, made by `/azure-setup` | A custom role at the lab subscription: reader, or reader plus writes of the listed types |
| `/azure-orchestrate` (main session) | Executes a server plan only with the run ID your approval page returned | What the server's role allows, minus what the server refuses |
| GitHub Actions | `app-azlab-github-plan` / `-apply` (OIDC, from `terraform/bootstrap`) | Plan on PRs; apply only in the `lab` environment |

`AGENT_PRINCIPAL_ID` (in `00-guardrails`) is for a single, separate agent identity. Leave it
unset when you use `/azure-setup`: setup assigns each server's role itself.

**Writes are subscription-wide.** The `azure-resources` writer's role covers the subscription,
not only `rg-sandbox-sdc-01`. What keeps prototypes in the sandbox: the approval page for
every write, the allowed type list, the `claude-created` tag on everything it creates, the
lab's Azure Policy (location, VM size, tags), and rule 3 below.

## Daily use

| You say | What happens |
| --- | --- |
| "Build the phase 2 network" | `/azure-lab`: reads the subscription, writes `02-network`, runs fmt / validate / tflint, asks once, opens the PR, reports the plan comment |
| "The apply finished, check it" | `/azure-lab` verify: every declared resource read live, expected vs found |
| "Is the lab still what the code says?" | Specialists read and compare; differences become a proposed PR. The nightly `drift-detection` workflow does the same with `plan` |
| "What does the lab cost this month?" | `azure-cost` reads |
| "Prototype a Key Vault in the sandbox, then delete it" | `/azure-orchestrate`: one approval page, then a second run to delete |
| "Tear down 02-network" | `/azure-lab`: the `terraform-destroy` workflow, which still waits for your approval in `lab` |

## Rules for the agent

1. Read anything; write through MCP only in `rg-sandbox-sdc-01`.
2. Anything worth keeping becomes a Terraform change in a pull request. Never an MCP write on a
   resource tagged `managed-by = terraform`.
3. Tag sandbox resources `managed-by = agent`, and delete them at the end of a session.
4. Never apply, destroy, import or merge; never approve the `lab` environment.
5. Never create resources outside `swedencentral` or `francecentral`, or VM sizes outside the allowed list
   (Azure Policy blocks this anyway).
6. Never write secrets, keys, emails or tenant details into the repo.

These rules are also in [`CLAUDE.md`](../CLAUDE.md), which Claude Code loads in this repository.

## Maintenance

- `/azure-setup status`: certificate expiry (warns 14 days ahead) and settings check.
  `/azure-setup rotate` replaces a certificate.
- `/azure-setup remove`: deletes only what setup created.
- `/plugin marketplace update claude-agents`: pulls new plugin versions.
