# 2. Networking

Status: **code ready, not deployed**. Exam objective: AZ-104 Implement and manage virtual networking.

## What it creates

| Resource | Notes |
| --- | --- |
| `rg-network-hub-sdc-01` | Hub resources |
| `nw-sdc-01` Network Watcher | Owned here because Azure's auto-created `NetworkWatcherRG` has no tags and the 00-guardrails policy denies it |
| `vnet-hub-sdc-01` 10.10.0.0/22 | `snet-shared`, `AzureFirewallSubnet`, `AzureFirewallManagementSubnet`, `AzureBastionSubnet` |
| `vnet-swe-sdc-01` 10.20.0.0/22 in `rg-swe-sdc-01` | `snet-app`, `snet-pe` |
| `vnet-ai-sdc-01` 10.30.0.0/22 in `rg-ai-sdc-01` | `snet-data`, `snet-pe` |
| Peerings hub ↔ each spoke | Forwarded traffic allowed (for the firewall) |
| NSGs on workload subnets | SSH from the hub only; HTTP 80 on `snet-app` (load balancer) |
| Private DNS zones | blob, vault, database; linked to all three VNets |
| VNet flow logs | `enable_flow_logs` (default true), 7-day retention |
| Bastion | `enable_bastion` (default **false**), `bastion_sku` Developer or Basic |
| Azure Firewall Basic + route tables | `enable_firewall` (default **false**) |

## Session toggles

```text
enable_bastion  = true   # Developer SKU is free if Sweden Central offers it; else bastion_sku = "Basic"
enable_firewall = true   # ~EUR 0.40/h + 2 public IPs: test, then set back to false and apply
```

Change the default in `variables.tf` in a PR (the repo keeps no tfvars), merge, approve the
apply; revert in a second PR at the end of the session.

## Exercises

- Network Watcher: IP flow verify and next hop from `vm-ai-jump` (03) to the SWE VMSS.
- With the firewall on, confirm `next hop` from a spoke is the firewall's private IP.

## Cost

About EUR 2/month by default (DNS zones ~EUR 0.45 each, flow-log storage and processing at
lab traffic). Bastion Basic ~EUR 0.19/h, Firewall Basic ~EUR 0.40/h while deployed.

Note: the flow-log storage account keeps shared key access on (Network Watcher has
historically required it). 06-devops-maturity's custom policy reports it as an audited
exception.

## Depends on

01-identity (`rg-swe-sdc-01`, `rg-ai-sdc-01`).
