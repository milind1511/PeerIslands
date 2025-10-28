variable "name" {
  description = "Globally unique name of the Azure Container Registry."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that hosts the registry."
  type        = string
}

variable "location" {
  description = "Azure region for the registry."
  type        = string
}

variable "sku" {
  description = "SKU tier for the registry (Basic, Standard, Premium)."
  type        = string
  default     = "Standard"
}

variable "public_network_access_enabled" {
  description = "Whether public network access is enabled."
  type        = bool
  default     = false
}

variable "network_default_action" {
  description = "Default action for the registry network ACLs."
  type        = string
  default     = "Deny"
}

variable "ip_rules" {
  description = "Static IP based exceptions for registry access."
  type = list(object({
    ip_range = string
    action   = optional(string, "Allow")
  }))
  default = []
}

variable "subnet_ids" {
  description = "Subnets allowed to reach the registry via service endpoints."
  type        = list(string)
  default     = []
}

variable "enable_diagnostics" {
  description = "Enable Azure Monitor diagnostic settings."
  type        = bool
  default     = true
}

variable "log_analytics_workspace_id" {
  description = "Optional Log Analytics workspace for diagnostics."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to the registry."
  type        = map(string)
  default     = {}
}
