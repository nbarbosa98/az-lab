output "acr_login_server" {
  value = azurerm_container_registry.devops.login_server
}

output "acr_name" {
  value = azurerm_container_registry.devops.name
}

output "container_app_url" {
  value = "https://${azurerm_container_app.hello.ingress[0].fqdn}"
}

output "aks_name" {
  value = var.enable_aks ? azurerm_kubernetes_cluster.devops[0].name : null
}
