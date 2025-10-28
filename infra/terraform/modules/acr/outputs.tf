output "id" {
  description = "Resource ID of the container registry."
  value       = azurerm_container_registry.this.id
}

output "login_server" {
  description = "Fully qualified login server for push/pull operations."
  value       = azurerm_container_registry.this.login_server
}

output "identity_principal_id" {
  description = "Managed identity principal ID assigned to the registry."
  value       = azurerm_container_registry.this.identity[0].principal_id
}
