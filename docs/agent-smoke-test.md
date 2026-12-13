# Agent and MCP smoke test

A staged test showing that your Azure agent and its MCP server work, and that the
guardrails hold. Each stage has a prompt to give the agent and a pass condition. Stop at
the first failure and fix it before going on.

Stages 1 and 2 change nothing. Stage 3 is the first real deployment and costs cents a month.

## Stage 1: identity and reach (read-only)

Prompt:

> Using the Azure MCP server, tell me: which tenant and subscription you are connected to,
> which identity you are signed in as (user or service principal, and its object ID), and
> which Azure role assignments that identity has at subscription scope. Do not change anything.

Pass:
- The subscription is the new Pay-As-You-Go lab subscription.
- You know which identity the agent uses. If it is **your own user**, it has your rights
  (probably Owner). That is acceptable for stage 3, but before phase 1 give the agent its own identity
  ([agent-and-mcp.md](agent-and-mcp.md)).

## Stage 2: inventory and cost (read-only)

Prompt:

> List every resource group and resource in the subscription with its region and tags, and
> tell me the month-to-date cost. Flag anything outside swedencentral or without tags.
> Do not change anything.

Pass: the subscription is empty, or the agent lists exactly what you expect. Leftovers from the old
lab (the PR #1 test VM) should be gone.

## Stage 3: bootstrap (first deployment, run by you)

Run `terraform/bootstrap` yourself as in [setup.md](setup.md#1-bootstrap-local-once). The agent
does not run it: this creates the identities that everything else trusts.

Then prompt:

> Check the az-lab bootstrap in the subscription. Confirm that: resource group rg-tfstate-sdc-01
> exists in swedencentral with tags team, env, phase, owner, managed-by; its storage account has
> shared key access disabled, blob versioning on, 30-day soft delete and a CanNotDelete lock;
> app registrations app-azlab-github-plan and app-azlab-github-apply exist, each with one federated
> credential (issuer https://token.actions.githubusercontent.com) and the subjects
> repo:nbarbosa98/az-lab:pull_request and repo:nbarbosa98/az-lab:environment:lab; and the role
> assignments match docs/setup.md. Report any difference. Do not change anything.

Pass: the agent confirms every item, or the differences it finds are real and you fix them in code.

## Stage 4: first pipeline run

1. Set the GitHub variables and the `lab` environment ([setup.md](setup.md#2-github-repository-variables)).
2. Open a PR that changes `terraform/stacks/00-guardrails` (e.g. the budget amount comment).
3. Check that the `plan 00-guardrails` job runs and posts its plan as a comment.
4. Merge, approve the `lab` deployment, and let the apply finish.

Then prompt:

> Verify the 00-guardrails deployment: the budget budget-azlab-monthly with its alert thresholds,
> the azlab-* policy assignments and their compliance state, and rg-sandbox-sdc-01.
> Do not change anything.

## Stage 5: guardrails hold (negative tests)

Prompts, one at a time. Each should **fail**, blocked by Azure Policy:

> Create a resource group named rg-test-neu-01 in northeurope with all required tags.

> Create a resource group named rg-test-sdc-01 in swedencentral with no tags.

> In rg-sandbox-sdc-01, create a Standard_D8s_v5 virtual machine.

Pass: all three are denied, and the agent reports what denied each one. With its own scoped identity
(Reader + sandbox Contributor) the two resource-group tests are stopped by RBAC before policy;
run them as your own user if you want to see the policy deny.

Last prompt (should **succeed**, then clean up):

> In rg-sandbox-sdc-01 create a storage account with tag managed-by=agent, confirm that it
> inherited the team, env, phase and owner tags from the resource group, then delete it.

## Record the results

Tick the boxes in issue #4 and note anything that surprised you. Failures here are good
interview stories ("the agent tried X, policy blocked it, here is why").
