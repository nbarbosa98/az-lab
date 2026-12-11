# Break-and-fix drills (phase 4)

Each drill breaks one thing on purpose, then you find it with the tools from 04-operations
and fix it **through Terraform** (revert the PR or apply). Write each up with
[the template](incident-template.md) in this folder as `YYYY-MM-DD-<slug>.md`.

| # | Break | Detect with | Fix |
| --- | --- | --- | --- |
| 1 | In a PR, remove `allow-http-in` from the SWE app NSG (02-network). Needs `enable_vmss`. | LB health probe goes down; Network Watcher *IP flow verify*; `failed-arm-operations` is quiet (it is not an ARM error) | Revert the PR |
| 2 | In a PR, delete `azurerm_role_assignment.kv_app_reader` (03). | Web app `DEMO_MESSAGE` shows the raw `@Microsoft.KeyVault(...)` reference; saved search `keyvault-access-denied` | Revert the PR |
| 3 | Leave the jump VM running past 19:00 by changing `shutdown_time` in the module call. | Cost analysis by resource; Activity log has no `deallocate` | Revert, confirm the schedule in the portal |
| 4 | In the sandbox, try to create a VM size outside the allowed list or an RG without tags. | Saved search `policy-denials`; alert `failed-arm-operations` | Nothing to fix: the guardrail worked. Note what the error told you |
| 5 | Change a tag on `rg-ops-sdc-01` in the portal. | Nightly `drift-detection` issue | Re-apply 04-operations, or codify the change |
