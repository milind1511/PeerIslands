variable "prefix" {
  description = "Short prefix used when naming resources."
  type        = string
}

variable "environment" {
  description = "Deployment environment label (e.g., prod, staging)."
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
}

variable "tags" {
  description = "Additional resource tags."
  type        = map(string)
  default     = {}
}

variable "address_space" {
  description = "CIDR blocks allocated to the hub virtual network."
  type        = list(string)
}

variable "dns_servers" {
  description = "Custom DNS servers if required."
  type        = list(string)
  default     = []
}

variable "subnets" {
  description = "Subnet definitions keyed by identifier."
  type = map(object({
    name              = string
    address_prefixes  = list(string)
    service_endpoints = optional(list(string))
    delegation = optional(list(object({
      name    = string
      service = string
      actions = optional(list(string))
    })))
  }))
}

variable "aks_subnet_key" {
  description = "Key referencing the subnet dedicated to AKS nodes."
  type        = string
}

variable "system_node_pool" {
  description = "Baseline system node pool configuration."
  type = object({
    name            = string
    vm_size         = string
    os_disk_size_gb = number
    node_count      = number
    max_pods        = number
  })
}

variable "user_node_pools" {
  description = "Optional list of user node pool definitions."
  type = list(object({
    name            = string
    vm_size         = string
    os_disk_size_gb = number
    node_count      = number
    max_pods        = number
    subnet_key      = string
  }))
  default = []
}

variable "network_profile" {
  description = "Service CIDR and outbound configuration for AKS."
  type = object({
    service_cidr          = string
    dns_service_ip        = string
    outbound_type         = string
    outbound_ports        = number
    outbound_idle_timeout = number
  })
}

variable "api_server_authorized_ip_ranges" {
  description = "Authorized public IP ranges for the API server. Leave empty for Azure defaults."
  type        = list(string)
  default     = []
}

variable "admin_group_object_ids" {
  description = "AAD group object IDs with cluster admin rights."
  type        = list(string)
  default     = []
}

variable "platform_admin_group_object_id" {
  description = "AAD group object ID used for platform administration."
  type        = string
}

variable "kubernetes_version" {
  description = "Specific AKS control plane version to deploy."
  type        = string
  default     = null
}

variable "private_cluster_enabled" {
  description = "Deploy AKS as a private cluster (recommended)."
  type        = bool
  default     = true
}

variable "aks_sku_tier" {
  description = "AKS SKU tier (Free or Paid)."
  type        = string
  default     = "Paid"
}

variable "aks_node_resource_group" {
  description = "Optional custom name for the managed node resource group."
  type        = string
  default     = null
}

variable "log_analytics_sku" {
  description = "SKU for the Log Analytics workspace."
  type        = string
  default     = "PerGB2018"
}

variable "log_analytics_retention_days" {
  description = "Log retention period in days."
  type        = number
  default     = 90
}

variable "log_analytics_daily_quota" {
  description = "Daily ingestion quota in GB (-1 for unlimited)."
  type        = number
  default     = -1
}

variable "acr_sku" {
  description = "Container registry SKU."
  type        = string
  default     = "Standard"
}

variable "acr_public_network_access_enabled" {
  description = "Enable public network access to the registry."
  type        = bool
  default     = false
}

variable "acr_network_default_action" {
  description = "Default action for registry network ACLs (Allow or Deny)."
  type        = string
  default     = "Deny"
}

variable "acr_ip_rules" {
  description = "Explicit IP ranges permitted to reach the registry."
  type = list(object({
    ip_range = string
    action   = optional(string, "Allow")
  }))
  default = []
}

variable "acr_subnet_ids" {
  description = "Subnets granted virtual network access to the registry."
  type        = list(string)
  default     = []
}

variable "key_vault_sku" {
  description = "Key Vault SKU (standard or premium)."
  type        = string
  default     = "standard"
}

variable "key_vault_soft_delete_retention_days" {
  description = "Retention period for soft-deleted secrets."
  type        = number
  default     = 90
}

variable "key_vault_public_network_access_enabled" {
  description = "Permit public network access to the vault."
  type        = bool
  default     = true
}

variable "key_vault_network_default_action" {
  description = "Default action for Key Vault network ACLs."
  type        = string
  default     = "Deny"
}

variable "key_vault_ip_rules" {
  description = "IP rules permitted to reach the Key Vault."
  type        = list(string)
  default     = []
}

variable "key_vault_subnet_ids" {
  description = "Subnets authorized to reach the Key Vault."
  type        = list(string)
  default     = []
}
