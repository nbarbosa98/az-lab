# Azure overall design

Status: Defined in code, deployment state not verified.

## Current design

This diagram shows what [../../infra/](../../infra/README.md) defines today. No run has
verified that it is deployed. Resource names come from `infra/parameters/dev.bicepparam`.

```mermaid
flowchart TB
    subgraph subscr["Subscription"]
        subgraph rg["Resource group: rg-vmtest-dev-frc"]
            nsg["Network security group: nsg-vmtest-dev-frc, default rules only"]
            subgraph vnet["Virtual network: vnet-vmtest-dev-frc"]
                snet["Subnet: snet-vm, private, no default outbound access"]
            end
            nic["Network interface: nic-vmtest-dev-frc, private IP only"]
            vm["Virtual machine: vm-vmtest-dev-frc, Ubuntu Server 24.04 LTS"]
            disk["OS disk: osdisk-vmtest-dev-frc, 30 GiB Standard SSD"]
            ident["System-assigned managed identity, no role assignments"]
        end
    end
    nsg -->|"associated with"| snet
    nic -->|"attached to"| snet
    vm -->|"uses"| nic
    vm -->|"boots from"| disk
    vm -->|"has"| ident
```

Not defined in code: public IP address, NAT gateway, Log Analytics workspace, backup,
role assignments, policy assignments, budgets.

## Target

Target only. Nothing in this diagram is built. Status per component is in
[landing-zone.md](landing-zone.md).

```mermaid
flowchart TB
    root["Tenant root group"] --> lab["Management group: lab"]
    lab --> platform["Management group: platform"]
    lab --> lzones["Management group: landing zones"]
    lab --> sandbox["Management group: sandbox"]
    policy["Policy baseline"] -.->|"assigned at"| lab
    subgraph subscr["Single subscription"]
        subgraph rgmgmt["Resource group: management"]
            law["Central Log Analytics workspace"]
            budget["Budgets and cost alerts"]
        end
        subgraph rgconn["Resource group: connectivity"]
            hubvnet["Hub virtual network"]
        end
        subgraph rgident["Resource group: identity"]
            identres["Identity resources"]
        end
        subgraph rgwork["Resource group: workload landing zone"]
            spokevnet["Spoke virtual network"]
            workload["Workload resources"]
        end
    end
    lzones -->|"holds"| subscr
    hubvnet ---|"peering"| spokevnet
    workload -.->|"diagnostics"| law
    hubvnet -.->|"diagnostics"| law
```

Low-cost defaults: no Azure Firewall, no Bastion, no VPN gateway.

## Change history

Run records are in [../../runs/](../../runs/README.md).

Last changed by run: none (initial scaffold).
