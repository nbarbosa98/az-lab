variable "name" {
  description = "VM name, e.g. vm-itops-jump-sdc-01."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  description = "Subnet for the NIC. The VM gets no public IP."
  type        = string
}

variable "size" {
  description = "VM size. Must be one of the sizes 00-guardrails allows."
  type        = string
  default     = "Standard_B2ats_v2"

  validation {
    condition = contains([
      "Standard_B2ats_v2", "Standard_B2als_v2", "Standard_B2as_v2", "Standard_B2s_v2",
      "Standard_D2s_v5", "Standard_D2as_v5",
    ], var.size)
    error_message = "Size is not in the lab's allowed list (00-guardrails)."
  }
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "OpenSSH public key. Password login is disabled."
  type        = string

  validation {
    condition     = can(regex("^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp256) ", var.admin_ssh_public_key))
    error_message = "admin_ssh_public_key must be an OpenSSH public key."
  }
}

variable "custom_data" {
  description = "cloud-init content (plain text, base64-encoded by the module)."
  type        = string
  default     = null
}

variable "user_assigned_identity_ids" {
  description = "User-assigned managed identities. A system-assigned identity is always enabled."
  type        = list(string)
  default     = []
}

variable "shutdown_time" {
  description = "Daily auto-shutdown time, HHmm."
  type        = string
  default     = "1900"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3])[0-5][0-9]$", var.shutdown_time))
    error_message = "shutdown_time must be HHmm, e.g. 1900."
  }
}

variable "shutdown_timezone" {
  description = "Windows time zone ID for the shutdown schedule."
  type        = string
  default     = "W. Europe Standard Time"
}

variable "tags" {
  type    = map(string)
  default = {}
}
