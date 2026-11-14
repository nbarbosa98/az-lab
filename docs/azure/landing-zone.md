# Azure landing zone

Status: Not built yet.

Target: a single-subscription, CAF-lite landing zone. One subscription, with resource groups
standing in for the management, connectivity, identity and workload landing zones. The
target diagram is in [overall-design.md](overall-design.md#target).

## Components

| Component | Purpose | Status | Managed by run |
| --- | --- | --- | --- |
| Management group: lab | Top of the lab hierarchy, under the tenant root group | Not built | |
| Management group: platform | Home for platform subscriptions, empty while there is one subscription | Not built | |
| Management group: landing zones | Home for the single subscription | Not built | |
| Management group: sandbox | Home for throwaway subscriptions, empty at first | Not built | |
| Subscription placement | The single subscription `<subscription>` placed under landing zones | Not built | |
| Resource group: management | Stands in for the management landing zone | Not built | |
| Central Log Analytics workspace | One workspace for platform and workload logs | Not built | |
| Resource group: connectivity | Stands in for the connectivity landing zone | Not built | |
| Hub virtual network | Shared network services | Not built | |
| Resource group: identity | Stands in for the identity landing zone | Not built | |
| Resource group: workload landing zone | One per workload | Not built | |
| Spoke virtual network | One per workload, peered to the hub | Not built | |
| Hub-spoke peering | Connects each spoke to the hub | Not built | |
| Policy baseline | Allowed locations, required tags, diagnostics, assigned at the lab management group | Not built | |
| Budgets and cost alerts | Spend limit alerts on the subscription | Not built | |

## Low-cost defaults

Left out on purpose:

- Azure Firewall
- Azure Bastion
- VPN gateway

## Existing infrastructure

The test VM defined in [../../infra/](../../infra/README.md) is outside this landing zone.
See the current design in [overall-design.md](overall-design.md#current-design).

## Change history

Run records are in [../../runs/](../../runs/README.md).

Last changed by run: none (initial scaffold).
