# 2. Networking

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-104: Implement and manage virtual networking

## Tasks

- [ ] Hub VNet and two spokes with peering
- [ ] NSGs and VNet flow logs (NSG flow logs are being retired); test with Network Watcher (IP flow verify, next hop)
- [ ] Private DNS zones linked to the hub
- [ ] Azure Bastion (Developer SKU if offered in West Europe, else Basic for one session)
- [ ] Azure Firewall Basic + route table: deploy, test and destroy in one session
- [ ] Private Endpoints for storage and SQL (together with phase 3)

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `02-network.tfstate`.
