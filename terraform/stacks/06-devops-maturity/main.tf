data "azurerm_subscription" "current" {}

# ===========================================================================
# Policy as code: custom definitions (rules in ./policies/*.json), one initiative,
# one assignment. Starts in Audit so nothing breaks; switch baseline_effect to Deny
# once the compliance view is clean.
# ===========================================================================

locals {
  effect_parameter = {
    effect = {
      type          = "String"
      allowedValues = ["Audit", "Deny", "Disabled"]
      defaultValue  = "Audit"
      metadata      = { displayName = "Effect" }
    }
  }
}

resource "azurerm_policy_definition" "rg_env_tag_values" {
  name         = "azlab-rg-env-tag-values"
  display_name = "az-lab: resource groups must use an allowed env tag value"
  description  = "Catches typos such as env=prod in a lab subscription."
  policy_type  = "Custom"
  mode         = "All"
  metadata     = jsonencode({ category = "Tags", version = "1.0.0" })
  policy_rule  = file("${path.module}/policies/rg-env-tag-values.json")
  parameters = jsonencode(merge(local.effect_parameter, {
    allowedValues = {
      type     = "Array"
      metadata = { displayName = "Allowed env values" }
    }
  }))
}

resource "azurerm_policy_definition" "storage_no_shared_key" {
  name         = "azlab-storage-no-shared-key"
  display_name = "az-lab: storage accounts must disable shared key access"
  description  = "Entra ID auth only. Known exception: the 02-network flow-log account."
  policy_type  = "Custom"
  mode         = "Indexed"
  metadata     = jsonencode({ category = "Storage", version = "1.0.0" })
  policy_rule  = file("${path.module}/policies/storage-no-shared-key.json")
  parameters   = jsonencode(local.effect_parameter)
}

resource "azurerm_policy_set_definition" "baseline" {
  name         = "azlab-baseline"
  display_name = "az-lab: custom baseline"
  description  = "Lab-specific rules on top of the 00-guardrails built-in assignments."
  policy_type  = "Custom"
  metadata     = jsonencode({ category = "az-lab", version = "1.0.0" })
  parameters = jsonencode({
    effect = local.effect_parameter.effect
    allowedEnvValues = {
      type     = "Array"
      metadata = { displayName = "Allowed env values" }
    }
  })

  policy_definition_reference {
    reference_id         = "rgEnvTagValues"
    policy_definition_id = azurerm_policy_definition.rg_env_tag_values.id
    parameter_values = jsonencode({
      effect        = { value = "[parameters('effect')]" }
      allowedValues = { value = "[parameters('allowedEnvValues')]" }
    })
  }

  policy_definition_reference {
    reference_id         = "storageNoSharedKey"
    policy_definition_id = azurerm_policy_definition.storage_no_shared_key.id
    parameter_values = jsonencode({
      effect = { value = "[parameters('effect')]" }
    })
  }
}

resource "azurerm_subscription_policy_assignment" "baseline" {
  name                 = "azlab-baseline"
  display_name         = "Lab: custom baseline (${var.baseline_effect})"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = azurerm_policy_set_definition.baseline.id
  parameters = jsonencode({
    effect           = { value = var.baseline_effect }
    allowedEnvValues = { value = var.allowed_env_values }
  })
}
