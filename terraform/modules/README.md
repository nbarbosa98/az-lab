# Modules

Reusable modules shared by stacks. A change here re-plans every stack in CI, and
`terraform-ci` runs each module's `terraform test` suite.

| Module | Used by | Version |
| --- | --- | --- |
| [`linux-vm`](linux-vm) | 03-compute-storage (jump VM) | 1.0.0 ([CHANGELOG](linux-vm/CHANGELOG.md)) |

Versioning: semantic versions in each module's CHANGELOG; tag releases as
`modules/<name>/vX.Y.Z`. Stacks use local paths in this monorepo; switch to
`git::https://github.com/nbarbosa98/az-lab.git//terraform/modules/<name>?ref=modules/<name>/vX.Y.Z`
when a stack should pin a release.
