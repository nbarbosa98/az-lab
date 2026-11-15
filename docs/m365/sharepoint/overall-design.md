# SharePoint Online overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    tenantset["Tenant sharing settings"] -->|"limit"| sites["Sites"]
    hubs["Hub sites"] -->|"associate"| sites
    m365groups["Microsoft 365 groups"] -->|"back"| sites
    sites -->|"contain"| libraries["Document libraries"]
    spgroups["SharePoint groups"] -->|"grant permissions on"| sites
    sites -->|"have"| sitesharing["Site sharing settings"]
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
