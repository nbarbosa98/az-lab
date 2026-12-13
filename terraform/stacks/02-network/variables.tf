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

variable "enable_bastion" {
  description = "Deploy Azure Bastion. Developer SKU is free but only offered in some regions; Basic is billed per hour (~EUR 0.19/h). Deploy for a session, then set back to false."
  type        = bool
  default     = false
}

variable "bastion_sku" {
  description = "Developer (free, no subnet or public IP) or Basic."
  type        = string
  default     = "Developer"

  validation {
    condition     = contains(["Developer", "Basic"], var.bastion_sku)
    error_message = "bastion_sku must be Developer or Basic."
  }
}

variable "enable_firewall" {
  description = "Deploy Azure Firewall Basic and route spoke traffic through it. Billed per hour (roughly EUR 0.40/h plus two public IPs): deploy, test and destroy in one session."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "VNet flow logs to a storage account (cents per month at lab traffic)."
  type        = bool
  default     = true
}
