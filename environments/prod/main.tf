module "platform" {
  source = "../../modules/platform"

  environment                = "prod"
  location                   = var.location
  name_suffix                = var.name_suffix
  tenant_id                  = var.tenant_id
  address_space              = "10.20.0.0/16"
  authorized_ip_ranges       = var.authorized_ip_ranges
  alert_emails               = var.alert_emails
  aks_admin_group_object_ids = var.aks_admin_group_object_ids

  # prod: SLA no control plane, 3 zonas, nós regulares
  aks_sku_tier          = "Standard"
  system_min_count      = 3
  system_max_count      = 5
  apps_min_count        = 3
  apps_max_count        = 10
  apps_spot             = false
  log_retention_in_days = 90
  log_daily_quota_gb    = 20

  monthly_budget    = 3000
  budget_start_date = var.budget_start_date
}
