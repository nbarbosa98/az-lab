variable "location" {
  description = "Default region for lab resources."
  type        = string
  default     = "swedencentral"
}

variable "allowed_locations" {
  description = "Regions Azure Policy allows. 'global' is needed for some global resources such as DNS zones."
  type        = list(string)
  default     = ["swedencentral", "francecentral", "global"]
}

variable "owner" {
  description = "Value for the owner tag."
  type        = string
  default     = "nelson"
}

variable "budget_amount" {
  description = "Monthly budget in the subscription's billing currency (EUR)."
  type        = number
  default     = 50
}

variable "budget_alert_amounts" {
  description = "Actual-spend amounts (EUR) that trigger an email. Converted to percentages of budget_amount."
  type        = list(number)
  default     = [10, 25, 50]
}

variable "budget_contact_emails" {
  description = "Emails for budget alerts. Set via TF_VAR_budget_contact_emails (GitHub variable), never commit them in a public repo."
  type        = list(string)
  sensitive   = true
}

variable "budget_start_date" {
  description = "First day of the budget period, RFC3339. Must be the first of a month, and not before the current month when the budget is created. Changing it later recreates the budget."
  type        = string
  default     = "2027-01-01T00:00:00Z"
}

variable "allowed_vm_skus" {
  description = "VM sizes the lab may deploy. Keeps an agent or a typo from launching something expensive."
  type        = list(string)
  # Sweden Central offers no B-series v1 (B1s, B2s...) to this subscription; v2 sizes are the cheapest.
  default = [
    "Standard_B2ats_v2", "Standard_B2als_v2", "Standard_B2as_v2", "Standard_B2s_v2",
    "Standard_D2s_v5", "Standard_D2as_v5",
  ]
}

variable "agent_principal_id" {
  description = "Object ID of the identity your Azure agent / MCP server uses. Empty until you have one."
  type        = string
  default     = ""
  nullable    = false
}
