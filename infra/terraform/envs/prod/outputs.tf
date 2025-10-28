output "resource_group_name" {
  description = "Name of the resource group hosting core infrastructure."
  value       = azurerm_resource_group.core.name
}

output "location" {
  description = "Azure region used for the deployment."
  value       = azurerm_resource_group.core.location
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS cluster."
  value       = module.aks.id
}

output "aks_kube_config" {
  description = "Admin kubeconfig for bootstrap access. Store securely and rotate after initial onboarding."
  value       = module.aks.kube_config
  sensitive   = true
}

output "acr_login_server" {
  description = "Registry login server for container pushes."
  value       = module.acr.login_server
}

output "key_vault_name" {
  description = "Name of the Key Vault storing shared secrets."
  value       = module.key_vault.name
}

output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace."
  value       = module.log_analytics.workspace_id
}
