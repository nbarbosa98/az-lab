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

variable "admin_ssh_public_key" {
  description = "OpenSSH public key for VMs (not a secret). Set via the ADMIN_SSH_PUBLIC_KEY GitHub variable. VMs and the scale set are skipped while it is empty."
  type        = string
  default     = ""
  nullable    = false
}

variable "enable_vmss" {
  description = "VM scale set + Standard Load Balancer + public IP. About EUR 25/month if left on (LB and IP bill hourly even at 0 instances): deploy for a session."
  type        = bool
  default     = false
}

variable "enable_jump_vm" {
  description = "Small Linux VM (B2ats_v2, 19:00 shutdown) in the AI spoke; also the backup target in 04-operations."
  type        = bool
  default     = false
}

variable "app_service_sku" {
  description = "App Service plan SKU. F1 is free; deployment slots need S1 or higher (about EUR 60/month): switch for a session."
  type        = string
  default     = "F1"
}

variable "enable_sql" {
  description = "Azure SQL logical server (Entra-only auth) and a Basic database (about EUR 4.5/month). The free offer needs the azapi provider, not used here."
  type        = bool
  default     = true
}

variable "enable_private_endpoints" {
  description = "Private endpoints for storage, Key Vault and SQL in the AI spoke (about EUR 7/month each) and public access off."
  type        = bool
  default     = false
}

variable "sql_admin_group" {
  description = "Entra group that administers Azure SQL."
  type        = string
  default     = "grp-azlab-itops"
}
