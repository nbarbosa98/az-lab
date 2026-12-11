data "azurerm_client_config" "current" {}

locals {
  region_code = "sdc"
  ssh_ready   = var.admin_ssh_public_key != ""

  base_tags = {
    env          = "lab"
    phase        = "03-compute-storage"
    owner        = var.owner
    "managed-by" = "terraform"
  }
  tags_swe = merge(local.base_tags, { team = "swe" })
  tags_ai  = merge(local.base_tags, { team = "ai" })
}

# Inputs from earlier stacks, looked up by name.
data "azurerm_resource_group" "swe" {
  name = "rg-swe-${local.region_code}-01"
}

data "azurerm_resource_group" "ai" {
  name = "rg-ai-${local.region_code}-01"
}

data "azurerm_subnet" "swe_app" {
  name                 = "snet-app"
  virtual_network_name = "vnet-swe-${local.region_code}-01"
  resource_group_name  = data.azurerm_resource_group.swe.name
}

data "azurerm_subnet" "ai_data" {
  name                 = "snet-data"
  virtual_network_name = "vnet-ai-${local.region_code}-01"
  resource_group_name  = data.azurerm_resource_group.ai.name
}

data "azurerm_subnet" "ai_pe" {
  name                 = "snet-pe"
  virtual_network_name = "vnet-ai-${local.region_code}-01"
  resource_group_name  = data.azurerm_resource_group.ai.name
}

resource "random_string" "suffix" {
  length  = 4
  upper   = false
  special = false
}

# ===========================================================================
# Key Vault (RBAC mode) and a managed identity that reads it
# ===========================================================================

resource "azurerm_user_assigned_identity" "app" {
  name                = "id-swe-app-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.swe.name
  location            = var.location
  tags                = local.tags_swe
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_key_vault" "ai" {
  name                          = "kv-ai-${local.region_code}-${random_string.suffix.result}"
  resource_group_name           = data.azurerm_resource_group.ai.name
  location                      = var.location
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false # lab: lets destroy + recreate reuse names
  public_network_access_enabled = !var.enable_private_endpoints
  tags                          = local.tags_ai
}

# The identity running Terraform writes the demo secret.
resource "azurerm_role_assignment" "kv_deployer" {
  scope                = azurerm_key_vault.ai.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
  description          = "Terraform writes lab secrets"
}

resource "azurerm_role_assignment" "kv_app_reader" {
  scope                = azurerm_key_vault.ai.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
  principal_type       = "ServicePrincipal"
  description          = "App Service reads secrets through its managed identity"
}

# Not a real secret: it proves the managed-identity read path. A new role assignment can
# take a few minutes to apply; if the first apply fails with 403 here, re-run it.
# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_key_vault_secret" "demo" {
  name         = "demo-message"
  value        = "Hello from Key Vault, read with a managed identity"
  key_vault_id = azurerm_key_vault.ai.id
  content_type = "text/plain"

  depends_on = [azurerm_role_assignment.kv_deployer]
}

# ===========================================================================
# App Service (Linux) reading the secret through a Key Vault reference
# ===========================================================================

resource "azurerm_service_plan" "swe" {
  name                = "asp-swe-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.swe.name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = local.tags_swe
}

locals {
  slots_supported = can(regex("^(S|P)", var.app_service_sku))
  app_settings = {
    DEMO_MESSAGE = "@Microsoft.KeyVault(SecretUri=${azurerm_key_vault_secret.demo.versionless_id})"
  }
}

# tflint-ignore: azurerm_app_service_missing_auto_heal_setting # F1 lab app, no production traffic to heal
resource "azurerm_linux_web_app" "swe" {
  name                                           = "app-swe-${local.region_code}-${random_string.suffix.result}"
  resource_group_name                            = data.azurerm_resource_group.swe.name
  location                                       = var.location
  service_plan_id                                = azurerm_service_plan.swe.id
  https_only                                     = true
  key_vault_reference_identity_id                = azurerm_user_assigned_identity.app.id
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false
  app_settings                                   = local.app_settings
  tags                                           = local.tags_swe

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  site_config {
    always_on           = var.app_service_sku != "F1" && var.app_service_sku != "D1"
    ftps_state          = "Disabled"
    minimum_tls_version = "1.2"
    application_stack {
      python_version = "3.12"
    }
  }
}

resource "azurerm_linux_web_app_slot" "staging" {
  count                                          = local.slots_supported ? 1 : 0
  name                                           = "staging"
  app_service_id                                 = azurerm_linux_web_app.swe.id
  https_only                                     = true
  key_vault_reference_identity_id                = azurerm_user_assigned_identity.app.id
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false
  app_settings                                   = local.app_settings
  tags                                           = local.tags_swe

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app.id]
  }

  site_config {
    always_on           = true
    ftps_state          = "Disabled"
    minimum_tls_version = "1.2"
    application_stack {
      python_version = "3.12"
    }
  }
}

# ===========================================================================
# Storage account with lifecycle management
# ===========================================================================

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_storage_account" "ai" {
  name                            = "staidata${local.region_code}${random_string.suffix.result}"
  resource_group_name             = data.azurerm_resource_group.ai.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  shared_access_key_enabled       = false
  default_to_oauth_authentication = true
  allow_nested_items_to_be_public = false
  public_network_access           = var.enable_private_endpoints ? "Disabled" : "Enabled"
  tags                            = local.tags_ai

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
  }
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_storage_container" "datasets" {
  name                  = "datasets"
  storage_account_id    = azurerm_storage_account.ai.id
  container_access_type = "private"
}

resource "azurerm_storage_management_policy" "ai" {
  storage_account_id = azurerm_storage_account.ai.id

  rule {
    name    = "age-out-datasets"
    enabled = true
    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["datasets/"]
    }
    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than    = 30
        tier_to_archive_after_days_since_modification_greater_than = 90
        delete_after_days_since_modification_greater_than          = 365
      }
      snapshot {
        delete_after_days_since_creation_greater_than = 30
      }
      version {
        delete_after_days_since_creation = 30
      }
    }
  }
}

# ===========================================================================
# Azure SQL: Entra-only authentication, admin = IT Ops group
# ===========================================================================

data "azuread_group" "sql_admin" {
  count        = var.enable_sql ? 1 : 0
  display_name = var.sql_admin_group
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_mssql_server" "ai" {
  count                         = var.enable_sql ? 1 : 0
  name                          = "sql-ai-${local.region_code}-${random_string.suffix.result}"
  resource_group_name           = data.azurerm_resource_group.ai.name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = !var.enable_private_endpoints # no firewall rules either way
  tags                          = local.tags_ai

  azuread_administrator {
    login_username              = var.sql_admin_group
    object_id                   = data.azuread_group.sql_admin[0].object_id
    azuread_authentication_only = true
  }
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_mssql_database" "ai" {
  count                = var.enable_sql ? 1 : 0
  name                 = "sqldb-ai-lab"
  server_id            = azurerm_mssql_server.ai[0].id
  sku_name             = "Basic"
  max_size_gb          = 2
  storage_account_type = "Local"
  zone_redundant       = false
  tags                 = local.tags_ai
}

# ===========================================================================
# Private endpoints (off by default) into the AI spoke, DNS zones from 02-network
# ===========================================================================

data "azurerm_private_dns_zone" "pe" {
  for_each            = var.enable_private_endpoints ? toset(["privatelink.blob.core.windows.net", "privatelink.vaultcore.azure.net", "privatelink.database.windows.net"]) : toset([])
  name                = each.key
  resource_group_name = "rg-network-hub-${local.region_code}-01"
}

locals {
  private_endpoints = var.enable_private_endpoints ? merge(
    {
      blob = { id = azurerm_storage_account.ai.id, subresource = "blob", zone = "privatelink.blob.core.windows.net" }
      kv   = { id = azurerm_key_vault.ai.id, subresource = "vault", zone = "privatelink.vaultcore.azure.net" }
    },
    var.enable_sql ? { sql = { id = azurerm_mssql_server.ai[0].id, subresource = "sqlServer", zone = "privatelink.database.windows.net" } } : {}
  ) : {}
}

resource "azurerm_private_endpoint" "ai" {
  for_each            = local.private_endpoints
  name                = "pe-ai-${each.key}-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.ai.name
  location            = var.location
  subnet_id           = data.azurerm_subnet.ai_pe.id
  tags                = local.tags_ai

  private_service_connection {
    name                           = "psc-${each.key}"
    private_connection_resource_id = each.value.id
    subresource_names              = [each.value.subresource]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [data.azurerm_private_dns_zone.pe[each.value.zone].id]
  }
}

# ===========================================================================
# Jump VM (shared module, 19:00 shutdown)
# ===========================================================================

module "jump_vm" {
  count                = var.enable_jump_vm && local.ssh_ready ? 1 : 0
  source               = "../../modules/linux-vm"
  name                 = "vm-ai-jump-${local.region_code}-01"
  resource_group_name  = data.azurerm_resource_group.ai.name
  location             = var.location
  subnet_id            = data.azurerm_subnet.ai_data.id
  admin_ssh_public_key = var.admin_ssh_public_key
  tags                 = local.tags_ai
}

# ===========================================================================
# VM scale set behind a Standard Load Balancer (off by default)
# ===========================================================================

locals {
  vmss_enabled = var.enable_vmss && local.ssh_ready
}

resource "azurerm_public_ip" "lb" {
  count               = local.vmss_enabled ? 1 : 0
  name                = "pip-lb-swe-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.swe.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags_swe
}

resource "azurerm_lb" "swe" {
  count               = local.vmss_enabled ? 1 : 0
  name                = "lbe-swe-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.swe.name
  location            = var.location
  sku                 = "Standard"
  tags                = local.tags_swe

  frontend_ip_configuration {
    name                 = "public"
    public_ip_address_id = azurerm_public_ip.lb[0].id
  }
}

resource "azurerm_lb_backend_address_pool" "swe" {
  count           = local.vmss_enabled ? 1 : 0
  name            = "web"
  loadbalancer_id = azurerm_lb.swe[0].id
}

resource "azurerm_lb_probe" "http" {
  count           = local.vmss_enabled ? 1 : 0
  name            = "http"
  loadbalancer_id = azurerm_lb.swe[0].id
  protocol        = "Http"
  port            = 80
  request_path    = "/"
}

resource "azurerm_lb_rule" "http" {
  count                          = local.vmss_enabled ? 1 : 0
  name                           = "http"
  loadbalancer_id                = azurerm_lb.swe[0].id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "public"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.swe[0].id]
  probe_id                       = azurerm_lb_probe.http[0].id
  disable_outbound_snat          = true # outbound goes through the explicit rule below
}

# New subnets have no default outbound access, so give the pool explicit SNAT for apt.
resource "azurerm_lb_outbound_rule" "swe" {
  count                   = local.vmss_enabled ? 1 : 0
  name                    = "outbound"
  loadbalancer_id         = azurerm_lb.swe[0].id
  protocol                = "All"
  backend_address_pool_id = azurerm_lb_backend_address_pool.swe[0].id

  frontend_ip_configuration {
    name = "public"
  }
}

resource "azurerm_linux_virtual_machine_scale_set" "swe" {
  count                           = local.vmss_enabled ? 1 : 0
  name                            = "vmss-swe-web-${local.region_code}-01"
  resource_group_name             = data.azurerm_resource_group.swe.name
  location                        = var.location
  sku                             = "Standard_B2ats_v2"
  instances                       = 1
  admin_username                  = "azureuser"
  disable_password_authentication = true
  upgrade_mode                    = "Manual"
  custom_data                     = base64encode(file("${path.module}/cloud-init.yaml"))
  tags                            = local.tags_swe

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.admin_ssh_public_key
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  network_interface {
    name    = "nic"
    primary = true
    ip_configuration {
      name                                   = "ipconfig"
      primary                                = true
      subnet_id                              = data.azurerm_subnet.swe_app.id
      load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.swe[0].id]
    }
  }

  boot_diagnostics {}

  lifecycle {
    ignore_changes = [instances] # autoscale owns the count
  }

  depends_on = [azurerm_lb_rule.http, azurerm_lb_outbound_rule.swe]
}

# Scale sets cannot use the VM auto-shutdown schedule; scale to 0 at 19:00 instead.
resource "azurerm_monitor_autoscale_setting" "vmss" {
  count               = local.vmss_enabled ? 1 : 0
  name                = "autoscale-vmss-swe-web"
  resource_group_name = data.azurerm_resource_group.swe.name
  location            = var.location
  target_resource_id  = azurerm_linux_virtual_machine_scale_set.swe[0].id
  tags                = local.tags_swe

  profile {
    name = "office-hours"
    capacity {
      default = 1
      minimum = 1
      maximum = 2
    }
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.swe[0].id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = 70
      }
      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_linux_virtual_machine_scale_set.swe[0].id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT10M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 25
      }
      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT10M"
      }
    }
    recurrence {
      timezone = "W. Europe Standard Time"
      days     = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
      hours    = [8]
      minutes  = [0]
    }
  }

  profile {
    name = "night"
    capacity {
      default = 0
      minimum = 0
      maximum = 0
    }
    recurrence {
      timezone = "W. Europe Standard Time"
      days     = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
      hours    = [19]
      minutes  = [0]
    }
  }
}
