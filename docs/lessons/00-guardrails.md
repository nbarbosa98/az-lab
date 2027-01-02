# Lesson 1: guardrails

Stack: [`terraform/stacks/00-guardrails`](../../terraform/stacks/00-guardrails).
Goal: decide what is allowed and what it may cost **before** anything else exists.

## The ideas

**Scope.** Azure is a tree: management group → subscription → resource group → resource. A
rule set at one level applies to everything below it. This stack works at subscription scope.

**RBAC and Policy are different controls.**

| | Question | Example |
| --- | --- | --- |
| RBAC | *Who* may act? | The SWE team may create VMs in its resource group |
| Policy | *What* is allowed? | Nobody may create one outside Sweden Central or France Central |

A request must pass both. Policy applies even to an Owner.

**Definition and assignment.** A policy *definition* is a rule. An *assignment* switches it on at
a scope with parameters. This stack uses Microsoft's built-in definitions, so it only creates
assignments.

**Effects** say what happens when a rule matches. This stack uses two:

- `Deny`: the request is refused.
- `Modify`: the request is changed, here by adding a missing tag. To fix resources that already
  exist, Policy needs an identity with permission to change them.

## Read the code

Open [`main.tf`](../../terraform/stacks/00-guardrails/main.tf).

| Block | What to notice |
| --- | --- |
| `data "azurerm_subscription" "current"` | Looks up the subscription, so its ID is never in the code |
| `locals` | `required_tags` is one list, reused by both tag rules |
| `azurerm_consumption_budget_subscription` | `dynamic "notification"` makes one alert per amount in the list. It converts euros to a percentage, because that is what Azure expects |
| `azurerm_resource_group.sandbox` | The only resource group here, for experiments |
| `azurerm_role_assignment.agent_*` | `count = ... ? 0 : 1` skips them when no agent ID is set |
| `allowed_locations`, `allowed_locations_rg` | Two rules, because the first one does not cover resource groups |
| `require_tag_on_rg` | `for_each` makes one assignment per tag. Effect: Deny |
| `inherit_tag` | One per tag. Effect: Modify, so it has an `identity` block |
| `inherit_tag_contributor` | Gives each of those identities the Tag Contributor role, and nothing more |

## Predict the plan

Answer before you open the plan comment. Assume the agent ID is not set.

1. How many resources will be created?
2. How many role assignments, and who receives them?
3. Which resource must exist before `inherit_tag_contributor`, and how does Terraform know?

<details><summary>Answers</summary>

1. **20:** 1 budget, 1 resource group, 13 policy assignments (3 + 5 required tags + 5 inherited
   tags) and 5 role assignments.
2. Five, one for the managed identity of each `inherit_tag` assignment.
3. The `inherit_tag` assignment. The role assignment reads `identity[0].principal_id` from it, and
   that reference creates the order. The ID shows as `(known after apply)` in the plan.

</details>

On a first deployment the plan must show **0 to change and 0 to destroy**. If it does not, stop
and find out why.

## Inspect it in the portal

- [ ] Subscription → Budgets: `budget-azlab-monthly` with four alerts
- [ ] Policy → Assignments: 13 assignments whose names start with "Lab:"
- [ ] Policy → Compliance: the first evaluation can take a while to appear
- [ ] Resource groups: `rg-sandbox-sdc-01` with five tags

## Break and fix

A new policy assignment can take up to about 30 minutes to be enforced. Take a break first.

**Experiment 1: no tags.** Predict the error, then run:

```bash
az group create --name rg-test-sdc-01 --location swedencentral
```

**Experiment 2: correct tags, wrong region.**

```bash
az group create --name rg-test-weu-01 --location westeurope --tags team=common env=lab phase=sandbox owner=nelson managed-by=manual
```

Both should fail with `RequestDisallowedByPolicy`, even though you are the subscription Owner. The
error names the assignment that refused it: find that assignment in `main.tf`.

If one succeeds, enforcement has probably not started yet. Delete the group and try again later:

```bash
az group delete --name rg-test-sdc-01
```

```bash
az group delete --name rg-test-weu-01
```

## Limits to remember

- A budget **alerts**; it does not stop spending. Cost data also arrives hours late.
- `Deny` blocks new and changed resources. Existing ones are only reported as non-compliant.
- Required-tag rules also block services that create their own untagged resource groups. That is
  why `02-network` creates its own Network Watcher.

## My notes

- What surprised me:
- What I would explain in an interview:
