# Module: linux-vm

Ubuntu 24.04 VM with a private NIC, SSH-key login only, system-assigned identity,
managed boot diagnostics and the lab's mandatory 19:00 auto-shutdown.

```hcl
module "jump" {
  source               = "../../modules/linux-vm"
  name                 = "vm-itops-jump-sdc-01"
  resource_group_name  = "rg-itops-sdc-01"
  location             = "swedencentral"
  subnet_id            = data.azurerm_subnet.app.id
  admin_ssh_public_key = var.admin_ssh_public_key
  tags                 = local.tags
}
```

Tests (offline, mocked provider): `terraform init -backend=false && terraform test`.

Versioning: see [CHANGELOG.md](CHANGELOG.md). Releases are tagged `modules/linux-vm/vX.Y.Z`.
