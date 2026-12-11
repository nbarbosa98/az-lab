# 6. DevOps maturity

Status: **code ready, not deployed**. Exam objective: AZ-400 Design and implement processes,
pipelines, security and compliance.

## What is in place

| Item | Where |
| --- | --- |
| Versioned module with tests | [`terraform/modules/linux-vm`](../../modules/linux-vm): CHANGELOG, `terraform test` with a mocked provider (no Azure needed), run by `terraform-ci` on every PR |
| Nightly drift detection | [`.github/workflows/drift-detection.yml`](../../../.github/workflows/drift-detection.yml): plan identity on main, `-detailed-exitcode`, opens or updates a `drift` issue per stack |
| Policy as code | This stack: two custom definitions (rules in [`policies/`](policies)), initiative `azlab-baseline`, assigned at subscription in **Audit** |

## Policy as code

| Definition | Rule |
| --- | --- |
| `azlab-rg-env-tag-values` | Resource groups must use an allowed `env` value (`lab`) |
| `azlab-storage-no-shared-key` | Storage accounts must disable shared key access (known exception: flow-log account) |

Workflow: deploy in Audit, read the compliance view, fix or exempt, then set
`baseline_effect = "Deny"`.

## Still to do (needs your judgment)

- **checkov hard-fail.** `terraform-ci` keeps `soft_fail: true`. Review the findings, fix or
  skip each with a reason in `.checkov.yaml`, then flip it.
- **Module tags.** Tag releases `modules/linux-vm/v1.0.0` once merged.

## Cost

Free (policy definitions and assignments have no charge).
