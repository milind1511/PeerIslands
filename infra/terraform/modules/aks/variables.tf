variable "name" {
  description = "Name of the AKS cluster."
  type        = string
}

variable "location" {
  description = "Azure region for the cluster."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that hosts the cluster."
  type        = string
}

variable "dns_prefix" {
  description = "DNS prefix used by the cluster API server."
  type        = string
}

variable "kubernetes_version" {
  description = "AKS version to deploy. Leave empty for default."
  type        = string
  default     = null
}

variable "private_cluster_enabled" {
  description = "Deploy cluster with private API server."
  type        = bool
  default     = true
}

variable "sku_tier" {
  description = "AKS SKU tier (Free or Paid)."
  type        = string
  default     = "Paid"
}

variable "node_resource_group" {
  description = "Optional custom node resource group name."
  type        = string
  default     = null
}

variable "system_node_pool" {
  description = "Configuration for the system node pool."
  type = object({
    name            = string
    vm_size         = string
    os_disk_size_gb = number
    node_count      = number
    max_pods        = number
    vnet_subnet_id  = string
  })
}

variable "user_node_pools" {
  description = "Additional user node pools."
  type = list(object({
    name            = string
    vm_size         = string
    os_disk_size_gb = number
    node_count      = number
    max_pods        = number
    vnet_subnet_id  = string
  }))
  default = []
}

variable "network_profile" {
  description = "Network profile for AKS."
  type = object({
    service_cidr          = string
    dns_service_ip        = string
    outbound_type         = string
    outbound_ports        = number
    outbound_idle_timeout = number
  })
}

variable "api_server_authorized_ip_ranges" {
  description = "Authorized IP ranges for private cluster egress to API server."
  type        = list(string)
  default     = null
}

variable "admin_group_object_ids" {
  description = "AAD group object IDs granted cluster admin role."
  type        = list(string)
  default     = null
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for monitoring."
  type        = string
  default     = null
}

variable "acr_id" {
  description = "Optional ACR resource ID for ACR pull permissions."
  type        = string
  default     = null
}

variable "key_vault_id" {
  description = "Optional Key Vault ID to grant workload identity secret access."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to cluster resources."
  type        = map(string)
  default     = {}
}
