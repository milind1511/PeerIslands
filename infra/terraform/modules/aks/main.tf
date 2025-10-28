terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0"
    }
  }
}

locals {
  aad_admin_groups = var.admin_group_object_ids == null ? [] : var.admin_group_object_ids
  api_server_ranges = var.api_server_authorized_ip_ranges == null ? [] : var.api_server_authorized_ip_ranges
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version
  private_cluster_enabled = var.private_cluster_enabled
  sku_tier                = var.sku_tier
  node_resource_group     = var.node_resource_group
  azure_policy_enabled    = true
  role_based_access_control_enabled = true
  oidc_issuer_enabled     = true
  workload_identity_enabled = true
  local_account_disabled    = true

  default_node_pool {
    name                = var.system_node_pool.name
    vm_size             = var.system_node_pool.vm_size
    os_disk_size_gb     = var.system_node_pool.os_disk_size_gb
    vnet_subnet_id      = var.system_node_pool.vnet_subnet_id
    max_pods            = var.system_node_pool.max_pods
    node_count          = var.system_node_pool.node_count
  }

  identity {
    type = "SystemAssigned"
  }

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    admin_group_object_ids = local.aad_admin_groups
  }

  dynamic "api_server_access_profile" {
    for_each = length(local.api_server_ranges) == 0 ? [] : [true]
    content {
      authorized_ip_ranges = local.api_server_ranges
    }
  }

  network_profile {
    network_plugin    = "azure"
    network_policy    = "azure"
    dns_service_ip    = var.network_profile.dns_service_ip
    service_cidr      = var.network_profile.service_cidr
    outbound_type     = var.network_profile.outbound_type
    load_balancer_profile {
      outbound_ports_allocated = var.network_profile.outbound_ports
      idle_timeout_in_minutes  = var.network_profile.outbound_idle_timeout
    }
  }

  dynamic "oms_agent" {
    for_each = var.log_analytics_workspace_id == null ? [] : [var.log_analytics_workspace_id]
    content {
      log_analytics_workspace_id = oms_agent.value
    }
  }

  tags = var.tags

  lifecycle {
    ignore_changes = [
      identity,
      default_node_pool[0].node_count
    ]
  }
}

resource "azurerm_kubernetes_cluster_node_pool" "user" {
  for_each = { for pool in var.user_node_pools : pool.name => pool }

  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  name                  = each.value.name
  vm_size               = each.value.vm_size
  os_disk_size_gb       = each.value.os_disk_size_gb
  mode                  = "User"
  max_pods              = each.value.max_pods
  vnet_subnet_id        = each.value.vnet_subnet_id
  node_count            = each.value.node_count

  tags = var.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  count                = var.acr_id == null ? 0 : 1
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}

resource "azurerm_role_assignment" "key_vault_secrets_user" {
  for_each             = var.key_vault_id == null ? {} : { kv = var.key_vault_id }
  scope                = each.value
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}
