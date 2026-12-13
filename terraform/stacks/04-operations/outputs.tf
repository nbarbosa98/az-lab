output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.ops.id
}

output "action_group_id" {
  value = azurerm_monitor_action_group.ops.id
}

output "recovery_services_vault" {
  value = azurerm_recovery_services_vault.ops.name
}
