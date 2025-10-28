output "vnet_id" {
  description = "Identifier of the created virtual network."
  value       = azurerm_virtual_network.this.id
}

output "subnet_ids" {
  description = "Map of subnet keys to subnet IDs."
  value       = { for key, subnet in azurerm_subnet.this : key => subnet.id }
}

output "aks_subnet_id" {
  description = "Subnet ID dedicated to AKS nodes."
  value       = var.aks_subnet_key == null ? null : azurerm_subnet.this[var.aks_subnet_key].id
}

output "aks_nsg_id" {
  description = "Network security group ID attached to the AKS subnet, if created."
  value       = length(azurerm_network_security_group.aks) == 0 ? null : azurerm_network_security_group.aks[0].id
}
