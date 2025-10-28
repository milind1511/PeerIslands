variable "location" {
  description = "Azure region for all networking resources."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group where networking assets are created."
  type        = string
}

variable "vnet_name" {
  description = "Name of the virtual network."
  type        = string
}

variable "address_space" {
  description = "CIDR blocks allocated to the virtual network."
  type        = list(string)
}

variable "dns_servers" {
  description = "Optional custom DNS servers for the VNet."
  type        = list(string)
  default     = []
}

variable "subnets" {
  description = "Subnet definitions keyed by logical name."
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
  description = "Key of the subnet in the subnets map used for AKS nodes."
  type        = string
  default     = null
}

variable "control_plane_source_ranges" {
  description = "Service tag or CIDR allowed to reach the AKS control plane."
  type        = string
  default     = "AzureCloud"
}

variable "tags" {
  description = "Tags applied to all networking resources."
  type        = map(string)
  default     = {}
}
