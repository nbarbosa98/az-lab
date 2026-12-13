# Runs offline: the azurerm provider is mocked, so no Azure credentials are needed.
#   cd terraform/modules/linux-vm && terraform init -backend=false && terraform test

mock_provider "azurerm" {}

# Throwaway public key; its private half was never saved.
variables {
  name                 = "vm-test-sdc-01"
  resource_group_name  = "rg-test-sdc-01"
  location             = "swedencentral"
  subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test-sdc-01/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet"
  admin_ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB9WWTEBWdzmgjEQ9r+6h3C4BE5TS+96xwJyymjnPQyn terraform-test-only"
}

run "defaults_follow_lab_conventions" {
  command = plan

  assert {
    condition     = azurerm_linux_virtual_machine.this.disable_password_authentication
    error_message = "Password authentication must be disabled."
  }

  assert {
    condition     = azurerm_dev_test_global_vm_shutdown_schedule.this.daily_recurrence_time == "1900"
    error_message = "VMs must shut down at 19:00 by default."
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.size == "Standard_B2ats_v2"
    error_message = "Default size should be the cheapest allowed size."
  }
}

run "rejects_disallowed_size" {
  command = plan

  variables {
    size = "Standard_D8s_v5"
  }

  expect_failures = [var.size]
}

run "rejects_bad_shutdown_time" {
  command = plan

  variables {
    shutdown_time = "7pm"
  }

  expect_failures = [var.shutdown_time]
}
