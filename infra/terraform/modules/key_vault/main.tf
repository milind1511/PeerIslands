terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0"
    }
  }
}

resource "azurerm_key_vault" "this" {
  name                        = var.name
  location                    = var.location
  resource_group_name         = var.resource_group_name
  tenant_id                   = var.tenant_id
  sku_name                    = var.sku_name
  purge_protection_enabled    = true
  soft_delete_retention_days  = var.soft_delete_retention_days
  rbac_authorization_enabled  = true
  public_network_access_enabled = var.public_network_access_enabled

  network_acls {
    bypass = "AzureServices"
    default_action = var.network_default_action
    ip_rules       = var.ip_rules
    virtual_network_subnet_ids = var.subnet_ids
  }

  tags = var.tags
}
