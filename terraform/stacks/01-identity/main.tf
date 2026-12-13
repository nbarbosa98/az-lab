data "azurerm_subscription" "current" {}

locals {
  region_code = "sdc"
  teams       = ["itops", "ai", "swe", "sec", "devops", "common"]

  base_tags = {
    env          = "lab"
    phase        = "01-identity"
    owner        = var.owner
    "managed-by" = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Entra security groups, one per team. The apply identity has Group.Create, so it
# owns (and can only manage) the groups it creates.
# ---------------------------------------------------------------------------

resource "azuread_group" "team" {
  for_each                = toset(local.teams)
  display_name            = "grp-azlab-${each.key}"
  description             = "az-lab team: ${each.key}. Managed by Terraform (01-identity)."
  security_enabled        = true
  prevent_duplicate_names = true
}

locals {
  memberships = merge([
    for team, ids in var.group_members : {
      for id in ids : "${team}-${id}" => { team = team, member = id }
    }
  ]...)
}

resource "azuread_group_member" "team" {
  for_each         = local.memberships
  group_object_id  = azuread_group.team[each.value.team].object_id
  member_object_id = each.value.member
}

# ---------------------------------------------------------------------------
# One resource group per team (rg-common-sdc-01 is the shared one).
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "team" {
  for_each = toset(local.teams)
  name     = "rg-${each.key}-${local.region_code}-01"
  location = var.location
  tags     = merge(local.base_tags, { team = each.key })
}

# ---------------------------------------------------------------------------
# RBAC from the team model (docs/conventions.md#team-model).
#
# The apply identity cannot grant Owner (ABAC condition in bootstrap), so every
# "Owner" in the table is implemented as Contributor here. IT Ops' subscription
# Owner stays a manual, ideally PIM-eligible, assignment.
# ---------------------------------------------------------------------------

locals {
  # Subscription scope
  subscription_roles = {
    itops  = "Contributor" # Owner in the table: manual
    ai     = "Reader"
    swe    = "Reader"
    devops = "Contributor"
    sec    = "Contributor"
  }

  # rg-common: every team except common is Contributor; own RG: Contributor (Owner in the table).
  # Other teams' RGs: ai/swe Reader (already inherited from subscription), devops/sec/itops
  # Contributor (already inherited from subscription). Only non-inherited grants are created.
  rg_roles = merge(
    { for t in ["ai", "swe"] : "${t}-common" => { team = t, rg = "common", role = "Contributor" } },
    { for t in ["ai", "swe"] : "${t}-own" => { team = t, rg = t, role = "Contributor" } },
  )
}

resource "azurerm_role_assignment" "team_subscription" {
  for_each             = local.subscription_roles
  scope                = data.azurerm_subscription.current.id
  role_definition_name = each.value
  principal_id         = azuread_group.team[each.key].object_id
  principal_type       = "Group"
  description          = "Team model: ${each.key} on subscription"
}

resource "azurerm_role_assignment" "team_rg" {
  for_each             = local.rg_roles
  scope                = azurerm_resource_group.team[each.value.rg].id
  role_definition_name = each.value.role
  principal_id         = azuread_group.team[each.value.team].object_id
  principal_type       = "Group"
  description          = "Team model: ${each.value.team} on rg-${each.value.rg}"
}

# Custom role at resource-group scope: AI can start/stop SWE compute.
data "azurerm_role_definition" "vm_operator" {
  name  = var.vm_operator_role_name
  scope = data.azurerm_subscription.current.id
}

resource "azurerm_role_assignment" "ai_vm_operator_swe" {
  scope              = azurerm_resource_group.team["swe"].id
  role_definition_id = data.azurerm_role_definition.vm_operator.role_definition_resource_id
  principal_id       = azuread_group.team["ai"].object_id
  principal_type     = "Group"
  description        = "Custom role example: AI may start/stop SWE VMs"
}

# ---------------------------------------------------------------------------
# Resource-scope RBAC example: a shared storage account in rg-common where only
# the AI team can read blobs (data plane).
# ---------------------------------------------------------------------------

resource "random_string" "common" {
  length  = 5
  upper   = false
  special = false
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_storage_account" "common" {
  name                            = "stcommon${local.region_code}${random_string.common.result}"
  resource_group_name             = azurerm_resource_group.team["common"].name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  shared_access_key_enabled       = false
  default_to_oauth_authentication = true
  allow_nested_items_to_be_public = false
  tags                            = merge(local.base_tags, { team = "common" })
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_storage_container" "shared" {
  name                  = "shared"
  storage_account_id    = azurerm_storage_account.common.id
  container_access_type = "private"
}

resource "azurerm_role_assignment" "ai_blob_reader" {
  scope                = azurerm_storage_account.common.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azuread_group.team["ai"].object_id
  principal_type       = "Group"
  description          = "Resource-scope example: AI reads shared blobs"
}

# ---------------------------------------------------------------------------
# Management groups (off by default). The apply identity needs Management Group
# Contributor at the tenant root group and Owner-level rights to move the
# subscription; grant those by hand only for the session that enables this.
# ---------------------------------------------------------------------------

resource "azurerm_management_group" "root" {
  count        = var.enable_management_groups ? 1 : 0
  name         = "mg-azlab"
  display_name = "az-lab"
}

resource "azurerm_management_group" "child" {
  for_each                   = var.enable_management_groups ? toset(["platform", "landing-zones", "sandbox"]) : toset([])
  name                       = "mg-azlab-${each.key}"
  display_name               = each.key
  parent_management_group_id = azurerm_management_group.root[0].id
}

resource "azurerm_management_group_subscription_association" "lab" {
  count               = var.enable_management_groups ? 1 : 0
  management_group_id = azurerm_management_group.child["landing-zones"].id
  subscription_id     = data.azurerm_subscription.current.id
}
