# Microsoft Entra overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    users["Users"] -->|"member of"| groups["Groups"]
    users -->|"assigned"| roles["Directory roles"]
    groups -->|"assigned"| roles
    capol["Conditional Access policies"] -->|"apply to"| groups
    capol -->|"use"| locations["Named locations"]
    capol -->|"protect"| apps["App registrations and enterprise apps"]
    apps -->|"hold"| perms["API permissions"]
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
