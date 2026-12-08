# 0. Guardrails

Deployed first, before anything that costs money.

- Monthly budget (€50) with email alerts at €10, €25, €50 actual spend and 100% forecast.
- Azure Policy at subscription scope: allowed locations, allowed locations for resource
  groups, allowed VM sizes, required tags on resource groups, tag inheritance.
- `rg-sandbox-weu-01` and the agent's Reader / sandbox Contributor assignments
  (only when `AGENT_PRINCIPAL_ID` is set).

Inputs from GitHub variables: `BUDGET_CONTACT_EMAILS` (required, JSON list),
`AGENT_PRINCIPAL_ID` (optional).
