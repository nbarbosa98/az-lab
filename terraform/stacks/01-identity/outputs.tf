output "group_object_ids" {
  description = "Entra group object IDs by team."
  value       = { for k, g in azuread_group.team : k => g.object_id }
}

output "resource_groups" {
  value = { for k, rg in azurerm_resource_group.team : k => rg.name }
}

output "common_storage_account" {
  value = azurerm_storage_account.common.name
}
