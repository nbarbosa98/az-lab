# Microsoft Teams overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    m365groups["Microsoft 365 groups"] -->|"back"| teams["Teams"]
    teams -->|"contain"| channels["Channels"]
    users["Users"] -->|"member of"| teams
    msgpol["Messaging policies"] -->|"assigned to"| users
    meetpol["Meeting policies"] -->|"assigned to"| users
    apppol["App permission and setup policies"] -->|"assigned to"| users
    extaccess["External and guest access settings"] -->|"govern"| teams
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
