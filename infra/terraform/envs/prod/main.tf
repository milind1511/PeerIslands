terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = ">= 2.50.0"
    }
  }
}

provider "azurerm" {
  features {}
}

provider "azuread" {}

data "azurerm_client_config" "current" {}

locals {
  tags = merge(
    {
      Environment = var.environment
      ManagedBy   = "terraform"
    },
    var.tags
  )

  rg_name = "${var.prefix}-${var.environment}-rg"
  workspace_name = "${var.prefix}-${var.environment}-law"
  acr_name = lower(replace("${var.prefix}${var.environment}acr", "-", ""))
  key_vault_name = lower(replace("${var.prefix}-${var.environment}-kv", "_", ""))
}

resource "azurerm_resource_group" "core" {
  name     = local.rg_name
  location = var.location
  tags     = local.tags
}

module "networking" {
  source = "../../modules/networking"

  resource_group_name         = azurerm_resource_group.core.name
  location                    = azurerm_resource_group.core.location
  vnet_name                   = "${var.prefix}-${var.environment}-vnet"
  address_space               = var.address_space
  dns_servers                 = var.dns_servers
  subnets                     = var.subnets
  aks_subnet_key              = var.aks_subnet_key
  control_plane_source_ranges = var.api_server_authorized_ip_ranges != null && length(var.api_server_authorized_ip_ranges) > 0 ? var.api_server_authorized_ip_ranges[0] : "AzureCloud"
  tags                        = local.tags
}

module "log_analytics" {
  source = "../../modules/log_analytics"

  name                = local.workspace_name
  resource_group_name = azurerm_resource_group.core.name
  location            = azurerm_resource_group.core.location
  sku                 = var.log_analytics_sku
  retention_in_days   = var.log_analytics_retention_days
  daily_quota_gb      = var.log_analytics_daily_quota
  tags                = local.tags
}

module "acr" {
  source = "../../modules/acr"

  name                          = local.acr_name
  resource_group_name           = azurerm_resource_group.core.name
  location                      = azurerm_resource_group.core.location
  sku                           = var.acr_sku
  public_network_access_enabled = var.acr_public_network_access_enabled
  network_default_action        = var.acr_network_default_action
  ip_rules                      = var.acr_ip_rules
  subnet_ids                    = var.acr_subnet_ids
  enable_diagnostics            = true
  log_analytics_workspace_id    = module.log_analytics.workspace_id
  tags                          = local.tags
}

module "key_vault" {
  source = "../../modules/key_vault"

  name                        = local.key_vault_name
  resource_group_name         = azurerm_resource_group.core.name
  location                    = azurerm_resource_group.core.location
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = var.key_vault_sku
  soft_delete_retention_days  = var.key_vault_soft_delete_retention_days
  public_network_access_enabled = var.key_vault_public_network_access_enabled
  network_default_action      = var.key_vault_network_default_action
  ip_rules                    = var.key_vault_ip_rules
  subnet_ids                  = var.key_vault_subnet_ids
  tags                        = local.tags
}

module "aks" {
  source = "../../modules/aks"

  name                = "${var.prefix}-${var.environment}-aks"
  resource_group_name = azurerm_resource_group.core.name
  location            = azurerm_resource_group.core.location
  dns_prefix          = "${var.prefix}-${var.environment}"
  kubernetes_version  = var.kubernetes_version
  private_cluster_enabled = var.private_cluster_enabled
  sku_tier                = var.aks_sku_tier
  node_resource_group     = var.aks_node_resource_group
  system_node_pool = {
    name            = var.system_node_pool.name
    vm_size         = var.system_node_pool.vm_size
    os_disk_size_gb = var.system_node_pool.os_disk_size_gb
    node_count      = var.system_node_pool.node_count
    max_pods        = var.system_node_pool.max_pods
    vnet_subnet_id  = module.networking.subnet_ids[var.aks_subnet_key]
  }
  user_node_pools             = [for pool in var.user_node_pools : {
    name            = pool.name
    vm_size         = pool.vm_size
    os_disk_size_gb = pool.os_disk_size_gb
    node_count      = pool.node_count
    max_pods        = pool.max_pods
    vnet_subnet_id  = module.networking.subnet_ids[pool.subnet_key]
  }]
  network_profile = {
    service_cidr          = var.network_profile.service_cidr
    dns_service_ip        = var.network_profile.dns_service_ip
    outbound_type         = var.network_profile.outbound_type
    outbound_ports        = var.network_profile.outbound_ports
    outbound_idle_timeout = var.network_profile.outbound_idle_timeout
  }
  api_server_authorized_ip_ranges = var.api_server_authorized_ip_ranges
  admin_group_object_ids          = var.admin_group_object_ids
  log_analytics_workspace_id      = module.log_analytics.workspace_id
  acr_id                          = module.acr.id
  key_vault_id                    = module.key_vault.id
  tags                            = local.tags
}

resource "azurerm_role_assignment" "aks_key_vault_admin" {
  scope                = module.key_vault.id
  role_definition_name = "Key Vault Administrator"
  principal_id         = var.platform_admin_group_object_id
}
