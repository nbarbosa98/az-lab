## What changes

<!-- Which stack/phase, and what resources are added, changed or destroyed. -->

## Why

<!-- The skill or exam objective this covers (AZ-104 / AZ-400). -->

## Checklist

- [ ] `terraform fmt` and `terraform validate` pass locally
- [ ] Plan reviewed in the PR comment; no unexpected destroys
- [ ] New resources carry the required tags and live in the phase's resource group
- [ ] Any VM has an auto-shutdown schedule; any expensive resource has a teardown note
- [ ] No secrets, emails or tfvars committed
- [ ] Docs / diagram updated if the architecture changed
