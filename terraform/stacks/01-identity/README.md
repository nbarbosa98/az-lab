# 1. Identity and governance

Status: **code ready, not deployed**. Exam objective: AZ-104 Manage Azure identities and governance.

## What it creates

| Resource | Notes |
| --- | --- |
| Entra groups `grp-azlab-{itops,ai,swe,sec,devops,common}` | Owned by the apply identity (Group.Create): it can manage only these groups |
| Group members | From `TF_VAR_group_members` (GitHub variable `GROUP_MEMBERS`, JSON map of object IDs). Empty by default |
| `rg-<team>-sdc-01` × 6 | One per team; `rg-common-sdc-01` is shared |
| RBAC, subscription scope | itops Contributor, devops Contributor, sec Contributor, ai Reader, swe Reader |
| RBAC, resource-group scope | ai and swe: Contributor on their own RG and on `rg-common` |
| RBAC, custom role | `Lab VM Operator` (defined in bootstrap) for ai on `rg-swe-sdc-01` |
| RBAC, resource scope | ai: Storage Blob Data Reader on the shared storage account in `rg-common` |
| Management groups | `enable_management_groups` (default **false**), see below |

## Design decisions (deviations from the team model table)

- **Owner becomes Contributor.** The apply identity's ABAC condition blocks granting Owner,
  User Access Administrator and RBAC Administrator, so every "Owner" cell is Contributor.
  This is the tighter design the conventions note asks about: teams can build in their RG
  but cannot grant access. IT Ops' subscription Owner stays a manual assignment.
- **Inherited grants are not duplicated.** devops/sec/itops Contributor at subscription
  already covers every RG; ai/swe Reader at subscription covers "Reader on other teams' RGs".
- **Custom role lives in bootstrap.** Only an Owner can write role definitions; giving the
  apply identity `roleDefinitions/write` would let it mint a role that bypasses the ABAC
  condition. 01-identity only *assigns* the role.
- **PIM is documented, not deployed.** Eligible assignments need Entra ID P2. Design: itops
  members eligible for Owner on the subscription for 4 h with justification and approval
  by a second admin; sec eligible for Security Admin.

## Management groups (optional)

`mg-azlab` → `mg-azlab-platform`, `mg-azlab-landing-zones`, `mg-azlab-sandbox`, with the
subscription under landing-zones. The apply identity cannot do this by default: it needs
**Management Group Contributor** on the tenant root group and rights to move the
subscription (Owner on it). Grant those by hand for one session, set
`enable_management_groups = true`, apply, then remove the grants. Moving the
00-guardrails policies to `mg-azlab` is a follow-up exercise (`terraform state mv` +
`azurerm_management_group_policy_assignment`).

## Cost

About EUR 0.05/month (the shared storage account). Groups, RGs and RBAC are free.

## Depends on

bootstrap (custom role). Later stacks look up the resource groups by name.
