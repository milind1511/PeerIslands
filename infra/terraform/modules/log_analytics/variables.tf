variable "name" {
  description = "Name of the Log Analytics workspace."
  type        = string
}

variable "location" {
  description = "Azure region where the workspace is deployed."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group to host the workspace."
  type        = string
}

variable "sku" {
  description = "Pricing tier of Log Analytics."
  type        = string
  default     = "PerGB2018"
}

variable "retention_in_days" {
  description = "Number of days to retain logs."
  type        = number
  default     = 30
}

variable "daily_quota_gb" {
  description = "Daily ingestion quota in GB (-1 keeps it unlimited)."
  type        = number
  default     = -1
}

variable "tags" {
  description = "Tags applied to the workspace."
  type        = map(string)
  default     = {}
}
