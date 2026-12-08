# 5. Containers

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-104 containers; AZ-400 build and release pipelines

## Tasks

- [ ] Azure Container Registry (Basic)
- [ ] Container Apps (consumption plan) running a sample app
- [ ] App build and deploy pipeline with OIDC; image pulled with a managed identity
- [ ] AKS free tier with a small node pool, then destroyed

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `05-containers.tfstate`.
