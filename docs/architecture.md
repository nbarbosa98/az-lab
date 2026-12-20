# Architecture

Target state with all phases applied and session toggles off (`*` = toggle). Update it as phases land.

```mermaid
flowchart LR
  subgraph GH[GitHub: nbarbosa98/az-lab]
    PR[Pull request] -->|OIDC: plan identity| PLAN[terraform plan]
    MAIN[main] -->|OIDC: apply identity\n'lab' env approval| APPLY[terraform apply]
  end

  subgraph SUB[Azure subscription - Sweden Central]
    subgraph STATE[rg-tfstate-sdc-01]
      ST[(State storage\nEntra auth, versioned, locked)]
    end
    subgraph GOV[Governance]
      BUD[Budget €50\nalerts €10/25/50]
      POL[Policy: regions, tags, VM sizes]
    end
    subgraph HUB[rg-network-hub-sdc-01]
      VHUB[vnet-hub\nBastion*, Firewall*, private DNS, Network Watcher]
    end
    subgraph SWE[rg-swe-sdc-01]
      VSWE[vnet-swe\nVMSS + LB*, App Service F1]
    end
    subgraph AI[rg-ai-sdc-01]
      VAI[vnet-ai\nStorage, Key Vault, SQL Basic,\nprivate endpoints*, jump VM*]
    end
    subgraph OPS[rg-ops-sdc-01]
      LAW[Log Analytics, alerts, Backup vault]
    end
    subgraph DEVOPS[rg-devops-sdc-01]
      ACA[ACR, Container Apps, AKS*]
    end
    subgraph COMMON[rg-common-sdc-01]
      STC[(shared storage)]
    end
    ENTRA[Entra groups grp-azlab-*] -.RBAC.-> SWE & AI & COMMON & DEVOPS
    SBX[rg-sandbox-sdc-01\nagent playground]
  end

  PLAN --> ST
  APPLY --> ST
  APPLY --> GOV & HUB & SWE & AI & OPS & DEVOPS
  ACA -.logs.-> LAW
  VAI -.diagnostics via policy.-> LAW
  VHUB <-->|peering| VSWE
  VHUB <-->|peering| VAI
  AGENT[Claude + azure-* MCP servers] -.read.-> SUB
  AGENT -->|prototypes, approval page| SBX
  AGENT -.Terraform PR.-> APPLY
```

`*` Off by default; turned on for a study session (see [cost.md](cost.md)).

The state account also holds `tfstate-bootstrap`, which only the Owner who ran bootstrap can reach.
