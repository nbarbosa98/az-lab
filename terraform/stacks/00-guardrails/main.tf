data "azurerm_subscription" "current" {}

locals {
  region_code = "weu"

  tags = {
    team         = "itops"
    env          = "lab"
    phase        = "00-guardrails"
    owner        = var.owner
    "managed-by" = "terraform"
  }

  required_tags = ["team", "env", "phase", "owner", "managed-by"]
}

# ---------------------------------------------------------------------------
# Cost guardrail: monthly budget with alerts at EUR 10 / 25 / 50 and a
# forecast warning. Budgets alert; they do NOT stop spending.
# ---------------------------------------------------------------------------

resource "azurerm_consumption_budget_subscription" "lab" {
  name            = "budget-azlab-monthly"
  subscription_id = data.azurerm_subscription.current.id
  amount          = var.budget_amount
  time_grain      = "Monthly"

  time_period {
    start_date = var.budget_start_date
  }

  dynamic "notification" {
    for_each = var.budget_alert_amounts
    content {
      enabled        = true
      operator       = "GreaterThanOrEqualTo"
      threshold      = floor(notification.value / var.budget_amount * 100)
      threshold_type = "Actual"
      contact_emails = var.budget_contact_emails
    }
  }

  notification {
    enabled        = true
    operator       = "GreaterThanOrEqualTo"
    threshold      = 100
    threshold_type = "Forecasted"
    contact_emails = var.budget_contact_emails
  }
}

# ---------------------------------------------------------------------------
# Sandbox resource group for the Azure agent (MCP). Changes elsewhere go
# through Terraform pull requests.
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "sandbox" {
  name     = "rg-sandbox-${local.region_code}-01"
  location = var.location
  tags     = merge(local.tags, { team = "common", phase = "sandbox" })
}

resource "azurerm_role_assignment" "agent_reader" {
  count                = var.agent_principal_id == "" ? 0 : 1
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Reader"
  principal_id         = var.agent_principal_id
}

resource "azurerm_role_assignment" "agent_sandbox_contributor" {
  count                = var.agent_principal_id == "" ? 0 : 1
  scope                = azurerm_resource_group.sandbox.id
  role_definition_name = "Contributor"
  principal_id         = var.agent_principal_id
}

# ---------------------------------------------------------------------------
# Policy baseline at subscription scope. Phase 1 moves this to a
# management group hierarchy.
# ---------------------------------------------------------------------------

locals {
  builtin = {
    allowed_locations    = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"
    allowed_locations_rg = "/providers/Microsoft.Authorization/policyDefinitions/e765b5de-1225-4ba3-bd56-1ac6695af988"
    require_tag_on_rg    = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"
    inherit_tag_from_rg  = "/providers/Microsoft.Authorization/policyDefinitions/ea3f2387-9b95-492a-a190-fcdc54f7b070"
    allowed_vm_skus      = "/providers/Microsoft.Authorization/policyDefinitions/cccc23c7-8427-4f53-ad12-b6a63eb452b3"
  }
}

resource "azurerm_subscription_policy_assignment" "allowed_locations" {
  name                 = "azlab-allowed-locations"
  display_name         = "Lab: allowed locations"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = local.builtin.allowed_locations
  parameters = jsonencode({
    listOfAllowedLocations = { value = var.allowed_locations }
  })
}

resource "azurerm_subscription_policy_assignment" "allowed_locations_rg" {
  name                 = "azlab-allowed-locations-rg"
  display_name         = "Lab: allowed locations for resource groups"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = local.builtin.allowed_locations_rg
  parameters = jsonencode({
    listOfAllowedLocations = { value = var.allowed_locations }
  })
}

resource "azurerm_subscription_policy_assignment" "allowed_vm_skus" {
  name                 = "azlab-allowed-vm-skus"
  display_name         = "Lab: allowed VM sizes"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = local.builtin.allowed_vm_skus
  parameters = jsonencode({
    listOfAllowedSKUs = { value = var.allowed_vm_skus }
  })
}

resource "azurerm_subscription_policy_assignment" "require_tag_on_rg" {
  for_each             = toset(local.required_tags)
  name                 = "azlab-require-rg-tag-${each.key}"
  display_name         = "Lab: require tag '${each.key}' on resource groups"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = local.builtin.require_tag_on_rg
  parameters = jsonencode({
    tagName = { value = each.key }
  })
}

# Modify effect: copies each required tag from the resource group to resources that miss it.
resource "azurerm_subscription_policy_assignment" "inherit_tag" {
  for_each             = toset(local.required_tags)
  name                 = "azlab-inherit-tag-${each.key}"
  display_name         = "Lab: inherit tag '${each.key}' from resource group"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = local.builtin.inherit_tag_from_rg
  location             = var.location
  parameters = jsonencode({
    tagName = { value = each.key }
  })

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "inherit_tag_contributor" {
  for_each             = azurerm_subscription_policy_assignment.inherit_tag
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Tag Contributor"
  principal_id         = each.value.identity[0].principal_id
}
