terraform {
  required_version = "~> 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  backend "azurerm" {
    resource_group_name = "rg-tfstate-sdc-01"
    container_name      = "tfstate"
    key                 = "06-devops-maturity.tfstate"
    use_azuread_auth    = true
  }
}

provider "azurerm" {
  features {}
  storage_use_azuread = true

  resource_provider_registrations = "none"
}
