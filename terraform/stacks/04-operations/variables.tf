variable "location" {
  description = "Region for lab resources."
  type        = string
  default     = "swedencentral"
}

variable "owner" {
  description = "Value for the owner tag."
  type        = string
  default     = "nelson"
}

variable "budget_contact_emails" {
  description = "Alert recipients (same GitHub variable as the budget). Sensitive: kept out of plan output in public PR comments."
  type        = list(string)
  sensitive   = true
}

variable "log_daily_quota_gb" {
  description = "Log Analytics daily ingestion cap in GB. Keeps a noisy resource from burning the budget."
  type        = number
  default     = 0.2
}

variable "enable_vm_backup" {
  description = "Protect the 03-compute-storage jump VM (needs enable_jump_vm there). About EUR 4/month plus storage."
  type        = bool
  default     = false
}

variable "enable_vmss_alerts" {
  description = "CPU metric alert on the 03-compute-storage scale set (needs enable_vmss there)."
  type        = bool
  default     = false
}
