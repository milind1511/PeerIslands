variable "name" {
  description = "Name of the Key Vault."
  type        = string
}

variable "location" {
  description = "Azure region for the Key Vault."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group hosting the Key Vault."
  type        = string
}

variable "tenant_id" {
  description = "Azure AD tenant ID for RBAC configuration."
  type        = string
}

variable "sku_name" {
  description = "Key Vault SKU (standard or premium)."
  type        = string
  default     = "standard"
}

variable "soft_delete_retention_days" {
  description = "Retention period for soft-deleted secrets."
  type        = number
  default     = 90
}

variable "public_network_access_enabled" {
  description = "Allow public network access to the vault."
  type        = bool
  default     = true
}

variable "network_default_action" {
  description = "Default action for vault network ACLs."
  type        = string
  default     = "Deny"
}

variable "ip_rules" {
  description = "Allowed IP ranges."
  type        = list(string)
  default     = []
}

variable "subnet_ids" {
  description = "Subnets permitted to access the vault."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to the vault."
  type        = map(string)
  default     = {}
}
