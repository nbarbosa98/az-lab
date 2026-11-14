# Microsoft 365 admin center overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    tenant["Tenant"] -->|"owns"| domains["Domains"]
    tenant -->|"holds"| subs["Subscriptions and licences"]
    subs -->|"assigned to"| users["Users and groups"]
    adminroles["Admin roles"] -->|"assigned to"| users
    orgset["Org settings"] -->|"configure"| services["Services"]
    health["Service health and message center"] -->|"report on"| services
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
