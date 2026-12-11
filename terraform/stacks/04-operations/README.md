# 4. Operations

Status: **code ready, not deployed**. Exam objective: AZ-104 Monitor and maintain Azure resources.

## What it creates

| Resource | Notes |
| --- | --- |
| `rg-ops-sdc-01` | |
| Log Analytics `log-ops-sdc-01` | 30-day retention, daily cap `log_daily_quota_gb` (0.2 GB) |
| Saved searches | Every file in [`kql/`](kql) becomes a saved search (category `az-lab`) |
| Subscription activity log → workspace | Feeds `AzureActivity` |
| DeployIfNotExists policies | Diagnostic logs for Key Vault, Recovery Services vaults and SQL databases, with remediation tasks |
| Action group `ag-ops-sdc-01` | Emails `BUDGET_CONTACT_EMAILS` (sensitive, redacted in plan comments) |
| Activity log alerts | Resource group deleted; Service Health incidents in Sweden Central |
| Log alert | More than 5 failed ARM operations in 15 min (policy and RBAC denials) |
| Metric alert | VMSS CPU > 80% (`enable_vmss_alerts`, needs 03 `enable_vmss`) |
| Recovery Services vault + daily VM policy (7 days) | Backup at 12:00 because VMs stop at 19:00 |
| Protected jump VM | `enable_vm_backup` (needs 03 `enable_jump_vm`) |

## Drills

Break-and-fix drills and the incident note template are in [docs/drills](../../../docs/drills).

## Cost

About EUR 2-3/month at lab volume (log alert ~EUR 1.4, a little ingestion; activity log
ingestion is free). Worst case with the cap hit every day: ~EUR 14/month. VM backup ~EUR 4/month
plus storage.

Note: the vault's soft delete is on (azurerm 5.x does not expose turning it off), so after
stopping protection the vault cannot be deleted for 14 days.

## Depends on

Nothing for the defaults; 03-compute-storage for the optional VM backup and VMSS alert.
