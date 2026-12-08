terraform {
  required_version = "~> 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.10"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
  }

  # Bootstrap keeps LOCAL state on purpose: it creates the remote state backend
  # that every other stack uses. Keep terraform.tfstate out of git (see .gitignore)
  # and back it up somewhere private, or migrate it into the new backend afterwards
  # (see docs/setup.md).
}

provider "azurerm" {
  # Uses ARM_SUBSCRIPTION_ID or your `az login` default subscription.
  features {}
  storage_use_azuread = true

  # Bootstrap runs as Owner, so it registers the resource providers that the stacks need.
  # The stacks themselves set resource_provider_registrations = "none" (plan identity is Reader).
  resource_provider_registrations = "core"
  resource_providers_to_register = [
    "Microsoft.Network",
    "Microsoft.Compute",
    "Microsoft.KeyVault",
    "Microsoft.Sql",
    "Microsoft.Web",
    "Microsoft.Insights",
    "Microsoft.OperationalInsights",
    "Microsoft.OperationsManagement",
    "Microsoft.RecoveryServices",
    "Microsoft.PolicyInsights",
    "Microsoft.Consumption",
    "Microsoft.CostManagement",
    "Microsoft.DevTestLab",
    "Microsoft.ContainerRegistry",
    "Microsoft.ContainerService",
    "Microsoft.App",
  ]
}

provider "azuread" {}
