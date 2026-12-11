variable "baseline_effect" {
  description = "Effect for the custom baseline initiative: Audit while you fix findings, then Deny."
  type        = string
  default     = "Audit"

  validation {
    condition     = contains(["Audit", "Deny", "Disabled"], var.baseline_effect)
    error_message = "baseline_effect must be Audit, Deny or Disabled."
  }
}

variable "allowed_env_values" {
  description = "Allowed values for the env tag."
  type        = list(string)
  default     = ["lab"]
}
