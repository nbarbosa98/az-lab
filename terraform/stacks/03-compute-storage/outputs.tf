output "key_vault_name" {
  value = azurerm_key_vault.ai.name
}

output "web_app_url" {
  value = "https://${azurerm_linux_web_app.swe.default_hostname}"
}

output "storage_account_name" {
  value = azurerm_storage_account.ai.name
}

output "sql_server_fqdn" {
  value = var.enable_sql ? azurerm_mssql_server.ai[0].fully_qualified_domain_name : null
}

output "jump_vm_id" {
  value = length(module.jump_vm) > 0 ? module.jump_vm[0].id : null
}

output "lb_public_ip" {
  value = local.vmss_enabled ? azurerm_public_ip.lb[0].ip_address : null
}
