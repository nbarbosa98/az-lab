# Microsoft Intune overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    groups["Entra groups"] -->|"scope"| enrol["Enrolment profiles and restrictions"]
    enrol -->|"bring in"| devices["Managed devices"]
    compliance["Compliance policies"] -->|"assigned to"| groups
    config["Configuration profiles"] -->|"assigned to"| groups
    apps["Apps"] -->|"assigned to"| groups
    appprot["App protection policies"] -->|"protect"| apps
    devices -->|"report state to"| compliance
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
