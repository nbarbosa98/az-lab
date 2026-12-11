variable "location" {
  description = "Azure region for the state backend."
  type        = string
  default     = "swedencentral"
}

variable "github_owner" {
  description = "GitHub user or organization that owns the repo."
  type        = string
  default     = "nbarbosa98"
}

variable "github_repo" {
  description = "GitHub repository name."
  type        = string
  default     = "az-lab"
}

variable "github_apply_environment" {
  description = "GitHub environment whose jobs may use the apply identity. Must match the workflows."
  type        = string
  default     = "lab"
}

variable "owner" {
  description = "Value for the owner tag."
  type        = string
  default     = "nelson"
}
