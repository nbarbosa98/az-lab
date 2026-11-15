# Microsoft Purview overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    senslabels["Sensitivity labels"] -->|"published by"| labelpol["Label policies"]
    labelpol -->|"scoped to"| scope["Users and groups"]
    dlp["Data loss prevention policies"] -->|"apply to"| locations["Locations: Exchange, SharePoint, OneDrive, Teams"]
    dlp -->|"match on"| senslabels
    retlabels["Retention labels"] -->|"published by"| retpol["Retention policies"]
    retpol -->|"apply to"| locations
    audit["Audit log"] -->|"records activity in"| locations
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
