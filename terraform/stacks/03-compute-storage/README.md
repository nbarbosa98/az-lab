# 3. Compute and storage

Status: **code ready, not deployed**. Exam objective: AZ-104 Deploy and manage compute
resources; Implement and manage storage.

## What it creates

| Resource | Default | Notes |
| --- | --- | --- |
| Key Vault `kv-ai-sdc-<rand>` | on | RBAC mode, 7-day soft delete, no purge protection (lab) |
| User-assigned identity `id-swe-app-sdc-01` | on | Key Vault Secrets User on the vault |
| Secret `demo-message` | on | Not a real secret; proves the managed-identity read path |
| App Service plan + Linux web app | on (F1) | Reads the secret through a Key Vault reference (`DEMO_MESSAGE`) |
| Deployment slot `staging` | only when `app_service_sku` is S1+ | Slot swap exercise |
| Storage `staidatasdc<rand>` + lifecycle rule | on | Entra-only auth; cool 30 d, archive 90 d, delete 365 d |
| Azure SQL server + Basic DB | on | Entra-only auth, admin = `grp-azlab-itops`, no firewall rules |
| Private endpoints (blob, vault, SQL) | off | `enable_private_endpoints`; turns public access off |
| Jump VM `vm-ai-jump-sdc-01` | off | `enable_jump_vm`; module `linux-vm`, 19:00 shutdown |
| VMSS + Standard LB + public IP | off | `enable_vmss`; cloud-init nginx; autoscale 1-2 by CPU, 0 at 19:00 |

VMs and the scale set also need the GitHub variable `ADMIN_SSH_PUBLIC_KEY` (an OpenSSH
public key; not a secret). Password login is disabled everywhere.

## Design notes

- **No Azure SQL free offer.** azurerm 5.16 has no argument for it (it needs the azapi
  provider). Basic (2 GB, ~EUR 4.5/month) is predictable; serverless would bill per second
  of activity.
- **Scale sets cannot use the VM auto-shutdown resource.** An autoscale profile sets
  capacity to 0 at 19:00 every day and back to 1 at 08:00 on weekdays.
- **Explicit outbound.** New subnets have no default outbound internet access, so the load
  balancer has an outbound rule (cloud-init needs apt).
- **First apply may fail with 403 on the secret.** A new role assignment takes minutes to
  propagate; re-run the apply job.

## Exercises

- Remove `kv_app_reader`, watch `DEMO_MESSAGE` fail to resolve (drill in docs/drills).
- Set `app_service_sku = "S1"`, deploy to `staging`, swap slots, set back to F1.
- Upload a blob to `datasets/` and check the lifecycle rule's next run.

## Cost

About EUR 5/month by default (SQL Basic; F1 and storage are free or cents).
`enable_vmss` ~EUR 25/month, `enable_jump_vm` ~EUR 4/month with shutdown, S1 ~EUR 2/day,
each private endpoint ~EUR 7/month.

## Depends on

01-identity (RGs, `grp-azlab-itops`), 02-network (subnets, DNS zones).
