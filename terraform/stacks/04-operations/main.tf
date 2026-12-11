data "azurerm_subscription" "current" {}

locals {
  region_code = "sdc"

  tags = {
    team         = "itops"
    env          = "lab"
    phase        = "04-operations"
    owner        = var.owner
    "managed-by" = "terraform"
  }

  # Saved searches: every .kql file in ./kql
  kql_files = fileset("${path.module}/kql", "*.kql")
}

resource "azurerm_resource_group" "ops" {
  name     = "rg-ops-${local.region_code}-01"
  location = var.location
  tags     = local.tags
}

# ===========================================================================
# Log Analytics
# ===========================================================================

resource "azurerm_log_analytics_workspace" "ops" {
  name                = "log-ops-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.ops.name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = var.log_daily_quota_gb
  tags                = local.tags
}

resource "azurerm_log_analytics_saved_search" "kql" {
  for_each                   = local.kql_files
  name                       = replace(trimsuffix(each.key, ".kql"), "-", "_")
  log_analytics_workspace_id = azurerm_log_analytics_workspace.ops.id
  category                   = "az-lab"
  display_name               = trimsuffix(each.key, ".kql")
  query                      = file("${path.module}/kql/${each.key}")
}

# Subscription activity log -> workspace (feeds AzureActivity and the alerts below).
resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  name                       = "diag-activity-to-log-ops"
  target_resource_id         = data.azurerm_subscription.current.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.ops.id

  dynamic "enabled_log" {
    for_each = ["Administrative", "Security", "ServiceHealth", "Alert", "Recommendation", "Policy", "Autoscale", "ResourceHealth"]
    content {
      category = enabled_log.value
    }
  }
}

# ===========================================================================
# Diagnostic settings through DeployIfNotExists policies
# ===========================================================================

locals {
  diag_policies = {
    keyvault = "/providers/Microsoft.Authorization/policyDefinitions/6b359d8f-f88d-4052-aa7c-32015963ecc1"
    rsv      = "/providers/Microsoft.Authorization/policyDefinitions/2f4d1c08-3695-41a7-a0a0-8db4a0e25233"
    sqldb    = "/providers/Microsoft.Authorization/policyDefinitions/6567d3f3-42d0-4cfb-9606-9741ba60fa07"
  }
}

resource "azurerm_subscription_policy_assignment" "diag" {
  for_each             = local.diag_policies
  name                 = "azlab-diag-${each.key}"
  display_name         = "Lab: send ${each.key} logs to log-ops"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = each.value
  location             = var.location
  parameters = jsonencode({
    logAnalytics  = { value = azurerm_log_analytics_workspace.ops.id }
    categoryGroup = { value = "allLogs" }
  })

  identity {
    type = "SystemAssigned"
  }
}

# The policies' remediation role (roleDefinitionIds in each definition).
resource "azurerm_role_assignment" "diag_policy" {
  for_each           = azurerm_subscription_policy_assignment.diag
  scope              = data.azurerm_subscription.current.id
  role_definition_id = "${data.azurerm_subscription.current.id}/providers/Microsoft.Authorization/roleDefinitions/92aaf0da-9dab-42b6-94a3-d43ce8d16293" # Log Analytics Contributor
  principal_id       = each.value.identity[0].principal_id
  principal_type     = "ServicePrincipal"
  description        = "DeployIfNotExists remediation for ${each.value.name}"
}

# Remediate resources that already existed before the assignment.
resource "azurerm_subscription_policy_remediation" "diag" {
  for_each             = azurerm_subscription_policy_assignment.diag
  name                 = "remediate-${each.key}"
  subscription_id      = data.azurerm_subscription.current.id
  policy_assignment_id = each.value.id

  depends_on = [azurerm_role_assignment.diag_policy]
}

# ===========================================================================
# Alerts
# ===========================================================================

resource "azurerm_monitor_action_group" "ops" {
  name                = "ag-ops-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.ops.name
  short_name          = "azlab-ops"
  tags                = local.tags

  # The list is sensitive, so the whole block is redacted in plans (public PR comments).
  dynamic "email_receiver" {
    for_each = var.budget_contact_emails
    content {
      name                    = "email-${email_receiver.key}"
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }
}

resource "azurerm_monitor_activity_log_alert" "rg_deleted" {
  name                = "alert-rg-deleted"
  resource_group_name = azurerm_resource_group.ops.name
  location            = "global"
  scopes              = [data.azurerm_subscription.current.id]
  description         = "A resource group was deleted."
  tags                = local.tags

  criteria {
    category       = "Administrative"
    operation_name = "Microsoft.Resources/subscriptions/resourceGroups/delete"
    status         = "Succeeded"
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}

resource "azurerm_monitor_activity_log_alert" "service_health" {
  name                = "alert-service-health"
  resource_group_name = azurerm_resource_group.ops.name
  location            = "global"
  scopes              = [data.azurerm_subscription.current.id]
  description         = "Azure service incidents in the lab region."
  tags                = local.tags

  criteria {
    category = "ServiceHealth"
    service_health {
      locations = ["Sweden Central", "Global"]
      events    = ["Incident"]
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "failed_ops" {
  name                 = "alert-failed-arm-operations"
  resource_group_name  = azurerm_resource_group.ops.name
  location             = var.location
  scopes               = [azurerm_log_analytics_workspace.ops.id]
  description          = "More than 5 failed control-plane operations in 15 minutes (policy denials, RBAC errors)."
  severity             = 3
  evaluation_frequency = "PT15M"
  window_duration      = "PT15M"
  tags                 = local.tags

  criteria {
    query                   = <<-KQL
      AzureActivity
      | where ActivityStatusValue == "Failure"
    KQL
    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 5
  }

  action {
    action_groups = [azurerm_monitor_action_group.ops.id]
  }

  depends_on = [azurerm_monitor_diagnostic_setting.activity_log]
}

data "azurerm_virtual_machine_scale_set" "swe" {
  count               = var.enable_vmss_alerts ? 1 : 0
  name                = "vmss-swe-web-${local.region_code}-01"
  resource_group_name = "rg-swe-${local.region_code}-01"
}

resource "azurerm_monitor_metric_alert" "vmss_cpu" {
  count               = var.enable_vmss_alerts ? 1 : 0
  name                = "alert-vmss-swe-cpu"
  resource_group_name = azurerm_resource_group.ops.name
  scopes              = [data.azurerm_virtual_machine_scale_set.swe[0].id]
  description         = "Scale set CPU above 80% for 15 minutes."
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachineScaleSets"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}

# ===========================================================================
# Backup
# ===========================================================================

resource "azurerm_recovery_services_vault" "ops" {
  name                = "rsv-ops-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.ops.name
  location            = var.location
  sku                 = "Standard"
  storage_mode_type   = "LocallyRedundant"
  tags                = local.tags
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_backup_policy_vm" "daily" {
  name                = "bkpol-vm-daily-7d"
  resource_group_name = azurerm_resource_group.ops.name
  recovery_vault_name = azurerm_recovery_services_vault.ops.name
  timezone            = "W. Europe Standard Time"

  backup {
    frequency = "Daily"
    time      = "12:00" # VMs shut down at 19:00, so back up while they run
  }

  retention_daily {
    count = 7
  }
}

data "azurerm_virtual_machine" "jump" {
  count               = var.enable_vm_backup ? 1 : 0
  name                = "vm-ai-jump-${local.region_code}-01"
  resource_group_name = "rg-ai-${local.region_code}-01"
}

resource "azurerm_backup_protected_vm" "jump" {
  count               = var.enable_vm_backup ? 1 : 0
  resource_group_name = azurerm_resource_group.ops.name
  recovery_vault_name = azurerm_recovery_services_vault.ops.name
  source_vm_id        = data.azurerm_virtual_machine.jump[0].id
  backup_policy_id    = azurerm_backup_policy_vm.daily.id
}
