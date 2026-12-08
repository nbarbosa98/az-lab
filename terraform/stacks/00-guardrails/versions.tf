terraform {
  required_version = "~> 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  # Partial backend config: storage_account_name is passed at init time
  # (-backend-config="storage_account_name=..."), see docs/setup.md.
  backend "azurerm" {
    resource_group_name = "rg-tfstate-weu-01"
    container_name      = "tfstate"
    key                 = "00-guardrails.tfstate"
    use_azuread_auth    = true
  }
}

provider "azurerm" {
  # Subscription and auth come from ARM_* environment variables
  # (OIDC in GitHub Actions, `az login` locally).
  features {}
  storage_use_azuread = true

  # The plan identity is Reader and cannot register resource providers.
  # Bootstrap (run as Owner) registers the standard set; add others by hand when needed.
  resource_provider_registrations = "none"
}
