data "azurerm_client_config" "current" {}

data "azurerm_subscription" "current" {}

locals {
  region_code = "weu"
  tags = {
    team         = "itops"
    env          = "lab"
    phase        = "bootstrap"
    owner        = var.owner
    "managed-by" = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Remote state backend
# ---------------------------------------------------------------------------

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_resource_group" "tfstate" {
  name     = "rg-tfstate-${local.region_code}-01"
  location = var.location
  tags     = local.tags
}

resource "azurerm_storage_account" "tfstate" {
  name                     = "sttfstate${local.region_code}${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.tfstate.name
  location                 = azurerm_resource_group.tfstate.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  shared_access_key_enabled       = false # Entra ID auth only, no access keys
  default_to_oauth_authentication = true
  allow_nested_items_to_be_public = false

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }

  tags = local.tags

  lifecycle {
    prevent_destroy = true # holds every stack's state
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"

  # The bootstrap runner needs data-plane rights before it can create the container.
  depends_on = [azurerm_role_assignment.runner_blob]

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_role_assignment" "runner_blob" {
  scope                = azurerm_storage_account.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_management_lock" "tfstate" {
  name       = "lock-tfstate-nodelete"
  scope      = azurerm_storage_account.tfstate.id
  lock_level = "CanNotDelete"
  notes      = "Holds Terraform state for every lab stack. Remove the lock deliberately before deleting."
}

# ---------------------------------------------------------------------------
# GitHub Actions identities (OIDC federated credentials, no client secrets)
# ---------------------------------------------------------------------------

data "azuread_application_published_app_ids" "well_known" {}

data "azuread_service_principal" "msgraph" {
  client_id = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]
}

locals {
  github_subject_prefix = "repo:${var.github_owner}/${var.github_repo}"

  identities = {
    plan = {
      display_name = "app-azlab-github-plan"
      # Pull request jobs. Read-only on Azure, can write state locks.
      subject     = "${local.github_subject_prefix}:pull_request"
      graph_roles = ["Group.Read.All", "User.Read.All", "Application.Read.All"]
    }
    apply = {
      display_name = "app-azlab-github-apply"
      # Only jobs that run in the protected GitHub environment (manual approval).
      subject     = "${local.github_subject_prefix}:environment:${var.github_apply_environment}"
      graph_roles = ["Group.ReadWrite.All", "User.Read.All", "Application.Read.All"]
    }
  }

  graph_role_grants = merge([
    for k, v in local.identities : {
      for role in v.graph_roles : "${k}-${role}" => { identity = k, role = role }
    }
  ]...)

  # Built-in role IDs that the apply identity must never assign or remove:
  # Owner, User Access Administrator, Role Based Access Control Administrator.
  privileged_role_ids = "8e3af657-a8ff-443c-a75c-2fe8c4bcb635, 18d7d88d-d35e-4fb5-a5c3-7773c20a72d9, f58310d9-a9f6-439a-9e8d-f62e7b41a168"
}

resource "azuread_application" "github" {
  for_each     = local.identities
  display_name = each.value.display_name
  owners       = [data.azurerm_client_config.current.object_id]
}

resource "azuread_service_principal" "github" {
  for_each  = local.identities
  client_id = azuread_application.github[each.key].client_id
  owners    = [data.azurerm_client_config.current.object_id]
}

resource "azuread_application_federated_identity_credential" "github" {
  for_each       = local.identities
  application_id = azuread_application.github[each.key].id
  display_name   = "github-${var.github_repo}-${each.key}"
  description    = "GitHub Actions OIDC for ${local.github_subject_prefix} (${each.key})"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = each.value.subject
}

# Microsoft Graph application permissions, granted with admin consent.
# The person running bootstrap needs Privileged Role Administrator or Global Administrator.
resource "azuread_app_role_assignment" "graph" {
  for_each            = local.graph_role_grants
  app_role_id         = data.azuread_service_principal.msgraph.app_role_ids[each.value.role]
  principal_object_id = azuread_service_principal.github[each.value.identity].object_id
  resource_object_id  = data.azuread_service_principal.msgraph.object_id
}

# --- Azure RBAC: plan identity -------------------------------------------------

resource "azurerm_role_assignment" "plan_reader" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Reader"
  principal_id         = azuread_service_principal.github["plan"].object_id
}

resource "azurerm_role_assignment" "plan_state" {
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Contributor" # needed for state locks
  principal_id         = azuread_service_principal.github["plan"].object_id
}

# --- Azure RBAC: apply identity ------------------------------------------------

resource "azurerm_role_assignment" "apply_contributor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.github["apply"].object_id
}

resource "azurerm_role_assignment" "apply_policy" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Resource Policy Contributor"
  principal_id         = azuread_service_principal.github["apply"].object_id
}

# Lets Terraform create role assignments (phase 1 RBAC, managed identities)
# but never grant or remove Owner, User Access Administrator or RBAC Administrator.
resource "azurerm_role_assignment" "apply_rbac_admin_constrained" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azuread_service_principal.github["apply"].object_id
  condition_version    = "2.0"
  condition            = <<-COND
    (
     (
      !(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})
     )
     OR
     (
      @Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAllValues:GuidNotEquals {${local.privileged_role_ids}}
     )
    )
    AND
    (
     (
      !(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})
     )
     OR
     (
      @Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAllValues:GuidNotEquals {${local.privileged_role_ids}}
     )
    )
  COND
}

resource "azurerm_role_assignment" "apply_state" {
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.github["apply"].object_id
}
