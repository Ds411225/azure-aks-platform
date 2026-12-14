locals {
  name = "${var.project}-${var.environment}"

  # nomes globais (ACR/Key Vault) sem hífen e com sufixo para evitar colisão
  compact = replace(local.name, "-", "")

  tags = merge(var.tags, {
    project     = var.project
    environment = var.environment
    managed_by  = "terraform"
  })
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source              = "../network"
  name                = local.name
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = var.address_space
  tags                = local.tags
}

module "observability" {
  source              = "../observability"
  name                = local.name
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  retention_in_days   = var.log_retention_in_days
  daily_quota_gb      = var.log_daily_quota_gb
  alert_emails        = var.alert_emails
  tags                = local.tags
}

module "aks" {
  source                     = "../aks"
  name                       = local.name
  location                   = var.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = var.tenant_id
  admin_group_object_ids     = var.aks_admin_group_object_ids
  sku_tier                   = var.aks_sku_tier
  subnet_id                  = module.network.aks_subnet_id
  authorized_ip_ranges       = var.authorized_ip_ranges
  system_min_count           = var.system_min_count
  system_max_count           = var.system_max_count
  apps_min_count             = var.apps_min_count
  apps_max_count             = var.apps_max_count
  apps_spot                  = var.apps_spot
  log_analytics_workspace_id = module.observability.log_analytics_workspace_id
  action_group_id            = module.observability.action_group_id
  tags                       = local.tags
}

module "registry" {
  source                      = "../registry"
  name                        = "acr${local.compact}${var.name_suffix}"
  location                    = var.location
  resource_group_name         = azurerm_resource_group.this.name
  kubelet_object_id           = module.aks.kubelet_object_id
  vnet_id                     = module.network.vnet_id
  private_endpoints_subnet_id = module.network.private_endpoints_subnet_id
  zone_redundancy_enabled     = var.environment == "prod"
  tags                        = local.tags
}

module "keyvault" {
  source                      = "../keyvault"
  name                        = "kv-${local.compact}-${var.name_suffix}"
  location                    = var.location
  resource_group_name         = azurerm_resource_group.this.name
  tenant_id                   = var.tenant_id
  vnet_id                     = module.network.vnet_id
  private_endpoints_subnet_id = module.network.private_endpoints_subnet_id
  log_analytics_workspace_id  = module.observability.log_analytics_workspace_id
  allowed_ip_ranges           = var.authorized_ip_ranges
  tags                        = local.tags
}

module "api_identity" {
  source              = "../workload-identity"
  name                = "platform-api-${var.environment}"
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  oidc_issuer_url     = module.aks.oidc_issuer_url
  namespace           = "platform-api"
  service_account     = "platform-api"
  key_vault_id        = module.keyvault.id
  tags                = local.tags
}

# Guardrail de custo: orçamento mensal com alerta em 80% e 100%
resource "azurerm_consumption_budget_resource_group" "this" {
  name              = "budget-${local.name}"
  resource_group_id = azurerm_resource_group.this.id
  amount            = var.monthly_budget
  time_grain        = "Monthly"

  time_period {
    start_date = var.budget_start_date
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    contact_emails = var.alert_emails
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_emails = var.alert_emails
  }
}
