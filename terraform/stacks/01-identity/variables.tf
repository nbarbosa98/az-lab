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

variable "group_members" {
  description = "Object IDs of users to add to each team group, e.g. { itops = [\"<object-id>\"] }. Set via TF_VAR_group_members; never commit IDs."
  type        = map(list(string))
  default     = {}
  nullable    = false

  validation {
    condition     = alltrue([for k in keys(var.group_members) : contains(["itops", "ai", "swe", "sec", "devops", "common"], k)])
    error_message = "Keys must be team names: itops, ai, swe, sec, devops, common."
  }
}

variable "enable_management_groups" {
  description = "Create mg-azlab -> platform / landing-zones / sandbox and move the subscription under landing-zones. Needs tenant-level rights the apply identity does not have: see README."
  type        = bool
  default     = false
}

variable "vm_operator_role_name" {
  description = "Custom role created by bootstrap (an Owner-only action)."
  type        = string
  default     = "Lab VM Operator"
}
