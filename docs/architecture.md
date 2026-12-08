# Architecture

Target state after phase 3. Update this diagram as each phase lands.

```mermaid
flowchart LR
  subgraph GH[GitHub: nbarbosa98/az-lab]
    PR[Pull request] -->|OIDC: plan identity| PLAN[terraform plan]
    MAIN[main] -->|OIDC: apply identity\n'lab' env approval| APPLY[terraform apply]
  end

  subgraph SUB[Azure subscription - West Europe]
    subgraph STATE[rg-tfstate-weu-01]
      ST[(State storage\nEntra auth, versioned, locked)]
    end
    subgraph GOV[Governance]
      BUD[Budget €50\nalerts €10/25/50]
      POL[Policy: regions, tags, VM sizes]
    end
    subgraph HUB[rg-network-hub-weu-01]
      VHUB[vnet-hub\nBastion, Firewall*, DNS]
    end
    subgraph SWE[rg-swe-weu-01]
      VSWE[vnet-swe\nVMSS + LB, App Service]
    end
    subgraph AI[rg-ai-weu-01]
      VAI[vnet-ai\nStorage PE, Key Vault, SQL]
    end
    subgraph OPS[rg-ops-weu-01]
      LAW[Log Analytics, alerts, Backup]
    end
    SBX[rg-sandbox-weu-01\nagent playground]
  end

  PLAN --> ST
  APPLY --> ST
  APPLY --> GOV & HUB & SWE & AI & OPS
  VHUB <-->|peering| VSWE
  VHUB <-->|peering| VAI
  AGENT[Azure agent + MCP] -.Reader.-> SUB
  AGENT -->|Contributor| SBX
```

`*` Azure Firewall is deployed only for study sessions, then destroyed.
