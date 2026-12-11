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

variable "app_image" {
  description = "Initial image for the container app. After the first app-build run, the workflow deploys new images and Terraform ignores the image field."
  type        = string
  default     = "mcr.microsoft.com/k8se/quickstart:latest"
}

variable "enable_aks" {
  description = "AKS (free control plane) with one Standard_B2s_v2 node, about EUR 1.5/day while it runs. Deploy for a session, then set back to false."
  type        = bool
  default     = false
}
