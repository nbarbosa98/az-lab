# Microsoft Defender overall design

Status: Not built yet.

## Overall design

Skeleton only. It shows the main object types and how they relate. A run replaces it in
place with the real design.

```mermaid
flowchart LR
    antiphish["Anti-phishing policies"] -->|"protect"| mail["Mail and collaboration"]
    safelinks["Safe Links policies"] -->|"protect"| mail
    safeattach["Safe Attachments policies"] -->|"protect"| mail
    onboarding["Device onboarding"] -->|"brings in"| devices["Onboarded devices"]
    mail -->|"raise"| alerts["Alerts"]
    devices -->|"raise"| alerts
    alerts -->|"grouped into"| incidents["Incidents"]
```

## Current state

| Object | Type | Purpose | Managed by run |
| --- | --- | --- | --- |

## Change history

Run records are in [../../../runs/](../../../runs/README.md).

Last changed by run: none (initial scaffold).
