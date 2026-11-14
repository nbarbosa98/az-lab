# Exchange Online overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    domains["Accepted domains"] -->|"give addresses to"| mailboxes["User mailboxes"]
    domains -->|"give addresses to"| shared["Shared mailboxes"]
    mailboxes -->|"member of"| dlists["Distribution groups"]
    mailboxes -->|"delegated access to"| shared
    connectors["Connectors"] -->|"route"| mailflow["Mail flow"]
    rules["Transport rules"] -->|"act on"| mailflow
    mailflow -->|"delivers to"| mailboxes
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
