# 5. Containers

Status: **code ready, not deployed**. Exam objective: AZ-104 containers; AZ-400 build and release pipelines.

## What it creates

| Resource | Notes |
| --- | --- |
| ACR `acrdevopssdc<rand>` (Basic) | Admin user off: Entra ID only |
| Identity `id-devops-aca-sdc-01` | AcrPull on the registry |
| Container Apps environment `cae-devops-sdc-01` | Consumption, logs to `log-ops-sdc-01` |
| Container app `ca-hello` | External ingress, scales 0-2, pulls with the managed identity |
| AKS `aks-devops-sdc-01` | `enable_aks` (default **false**): free tier, 1 × Standard_B2s_v2, OIDC + workload identity, Azure RBAC, local accounts off |

## App pipeline

[`.github/workflows/app-build.yml`](../../../.github/workflows/app-build.yml) builds
[`apps/hello`](../../../apps/hello), pushes `hello:<sha>` to ACR with the apply identity
(OIDC, `lab` environment) and rolls `ca-hello` to it. Terraform ignores the image field so
the two do not fight: Terraform owns the infrastructure, the pipeline owns the release.

## Risks to check on first deploy

- AKS creates `rg-devops-aks-nodes-sdc-01` itself. The 00-guardrails policy requires tags on
  resource groups; AKS copies cluster tags to the node resource group, but if creation is
  denied, add a policy exemption for that RG in 00-guardrails.

## Cost

About EUR 5/month by default (ACR Basic ~EUR 4.6; Container Apps stay in the free grant
at lab traffic). AKS ~EUR 1.5/day while the node runs.

## Depends on

01-identity (`rg-devops-sdc-01`), 04-operations (Log Analytics workspace).
