# Bootstrap

Run once, locally, as a subscription Owner who is also Global Administrator (or Privileged
Role Administrator) in Entra ID. Steps: [docs/setup.md](../../docs/setup.md).

Creates:

| Resource | Why here |
| --- | --- |
| `rg-tfstate-sdc-01`, storage `sttfstatesdc<rand>` | State backend: Entra-only auth, versioning, 30-day soft delete, delete lock, `prevent_destroy` |
| Containers `tfstate` and `tfstate-bootstrap` | Pipeline identities can reach only `tfstate`; bootstrap's own state lives in `tfstate-bootstrap` |
| `app-azlab-github-plan` | Reader on the subscription, Graph read; trusts PRs and `main` (drift detection) |
| `app-azlab-github-apply` | Contributor, Resource Policy Contributor, RBAC Administrator that cannot grant Owner / UAA / RBAC Admin; Graph `Group.Create` (manages only groups it owns); trusts the `lab` environment |
| Custom role `Lab VM Operator` | Role definitions need Owner; 01-identity assigns it |
| Resource provider registrations | The stacks run with `resource_provider_registrations = "none"` |

## State

Bootstrap starts with local state, because it creates the backend. After the first apply,
migrate it into the `tfstate-bootstrap` container: see
[docs/setup.md](../../docs/setup.md#bootstrap-state). Once migrated, `backend.tf` holds that
configuration and the storage account name is passed at init time.
