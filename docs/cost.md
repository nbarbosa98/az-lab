# Cost

Estimates for Sweden Central in EUR, December 2026, at lab traffic. They are **estimates**,
not quotes: check the [pricing calculator](https://azure.microsoft.com/pricing/calculator/)
before turning on anything billed per hour. Actual spend: Cost Management → Cost analysis,
and the budget emails at €10 / €25 / €50.

## Defaults (everything merged and applied, all toggles off)

| Stack | Billed items | ~EUR / month |
| --- | --- | --- |
| bootstrap | State storage (KB of data) | < 0.10 |
| 00-guardrails | Budget, policy | 0 |
| 01-identity | Shared storage account | < 0.10 |
| 02-network | 3 private DNS zones, flow logs + storage | ~2 |
| 03-compute-storage | SQL Basic; F1 App Service, Key Vault, storage are free or cents | ~5 |
| 04-operations | 1 log alert rule, small Log Analytics ingestion | ~2-3 (cap: ~14 worst case) |
| 05-containers | ACR Basic; Container Apps scale to zero | ~5 |
| 06-devops-maturity | Policy | 0 |
| **Total** | | **~15** |

## Session toggles

Turn on for a study session, then turn off in a follow-up PR (or run `terraform-destroy`
for the stack).

| Toggle | Stack | ~EUR | Note |
| --- | --- | --- | --- |
| `enable_vmss` | 03 | ~25 / month | LB + public IP bill hourly even at 0 instances |
| `enable_jump_vm` | 03 | ~4 / month | B2ats_v2, stops at 19:00 |
| `app_service_sku = "S1"` | 03 | ~2 / day | Needed for slots |
| `enable_private_endpoints` | 03 | ~7 / month each (×3) | |
| `enable_bastion` (Basic) | 02 | ~0.19 / hour | Developer SKU is free where offered |
| `enable_firewall` | 02 | ~0.40 / hour + IPs | Basic SKU |
| `enable_vm_backup` | 04 | ~4 / month + storage | |
| `enable_aks` | 05 | ~1.5 / day | Free control plane, 1 node |

Leaving the Firewall on for a month costs more than the whole budget. The budget only alerts.
