data "azurerm_client_config" "current" {}

locals {
  region_code = "sdc"

  tags = {
    team         = "devops"
    env          = "lab"
    phase        = "05-containers"
    owner        = var.owner
    "managed-by" = "terraform"
  }
}

data "azurerm_resource_group" "devops" {
  name = "rg-devops-${local.region_code}-01" # created by 01-identity
}

data "azurerm_log_analytics_workspace" "ops" {
  name                = "log-ops-${local.region_code}-01" # created by 04-operations
  resource_group_name = "rg-ops-${local.region_code}-01"
}

resource "random_string" "suffix" {
  length  = 4
  upper   = false
  special = false
}

# ===========================================================================
# Container registry
# ===========================================================================

resource "azurerm_container_registry" "devops" {
  name                = "acrdevops${local.region_code}${random_string.suffix.result}"
  resource_group_name = data.azurerm_resource_group.devops.name
  location            = var.location
  sku                 = "Basic"
  admin_enabled       = false # Entra ID only: managed identities pull, OIDC pushes
  tags                = local.tags
}

# ===========================================================================
# Container Apps (consumption, scales to zero)
# ===========================================================================

resource "azurerm_user_assigned_identity" "aca" {
  name                = "id-devops-aca-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.devops.name
  location            = var.location
  tags                = local.tags
}

resource "azurerm_role_assignment" "aca_pull" {
  scope                = azurerm_container_registry.devops.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.aca.principal_id
  principal_type       = "ServicePrincipal"
  description          = "Container app pulls images with its managed identity"
}

resource "azurerm_container_app_environment" "devops" {
  name                       = "cae-devops-${local.region_code}-01"
  resource_group_name        = data.azurerm_resource_group.devops.name
  location                   = var.location
  log_analytics_workspace_id = data.azurerm_log_analytics_workspace.ops.id
  tags                       = local.tags
}

resource "azurerm_container_app" "hello" {
  name                         = "ca-hello"
  resource_group_name          = data.azurerm_resource_group.devops.name
  container_app_environment_id = azurerm_container_app_environment.devops.id
  revision_mode                = "Single"
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aca.id]
  }

  registry {
    server   = azurerm_container_registry.devops.login_server
    identity = azurerm_user_assigned_identity.aca.id
  }

  ingress {
    external_enabled = true
    target_port      = 80
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0
    max_replicas = 2

    container {
      name   = "hello"
      image  = var.app_image
      cpu    = 0.25
      memory = "0.5Gi"
    }
  }

  lifecycle {
    # The app-build workflow deploys new images; Terraform owns everything else.
    ignore_changes = [template[0].container[0].image]
  }

  depends_on = [azurerm_role_assignment.aca_pull]
}

# ===========================================================================
# AKS (off by default)
# ===========================================================================

resource "azurerm_kubernetes_cluster" "devops" {
  count               = var.enable_aks ? 1 : 0
  name                = "aks-devops-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.devops.name
  location            = var.location
  dns_prefix          = "aks-devops-${local.region_code}"
  sku_tier            = "Free"
  # AKS creates this group itself and copies the cluster tags onto it, which the
  # 00-guardrails "require tag" policy needs.
  node_resource_group       = "rg-devops-aks-nodes-${local.region_code}-01"
  oidc_issuer_enabled       = true
  workload_identity_enabled = true
  local_account_disabled    = true
  tags                      = local.tags

  default_node_pool {
    name                        = "system"
    vm_size                     = "Standard_B2s_v2"
    node_count                  = 1
    os_disk_size_gb             = 30
    temporary_name_for_rotation = "systemtmp"
  }

  # Manual = classic node pools (Auto would be node auto-provisioning).
  node_provisioning_profile {
    mode = "Manual"
  }

  identity {
    type = "SystemAssigned"
  }

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
    tenant_id          = data.azurerm_client_config.current.tenant_id
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
  }
}

resource "azurerm_role_assignment" "aks_pull" {
  count                = var.enable_aks ? 1 : 0
  scope                = azurerm_container_registry.devops.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.devops[0].kubelet_identity[0].object_id
  principal_type       = "ServicePrincipal"
  description          = "AKS nodes pull from the lab registry"
}
