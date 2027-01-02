# No passwords here, but the repo is public: docs/setup.md says which go in as GitHub secrets.

output "AZURE_TENANT_ID" {
  value = data.azurerm_client_config.current.tenant_id
}

output "AZURE_SUBSCRIPTION_ID" {
  value = data.azurerm_subscription.current.subscription_id
}

output "AZURE_CLIENT_ID_PLAN" {
  value = azuread_application.github["plan"].client_id
}

output "AZURE_CLIENT_ID_APPLY" {
  value = azuread_application.github["apply"].client_id
}

output "TFSTATE_RESOURCE_GROUP" {
  value = azurerm_resource_group.tfstate.name
}

output "TFSTATE_STORAGE_ACCOUNT" {
  value = azurerm_storage_account.tfstate.name
}

output "TFSTATE_CONTAINER" {
  value = azurerm_storage_container.tfstate.name
}

output "TFSTATE_BOOTSTRAP_CONTAINER" {
  value = azurerm_storage_container.bootstrap.name
}

output "VM_OPERATOR_ROLE_NAME" {
  value = azurerm_role_definition.vm_operator.name
}
