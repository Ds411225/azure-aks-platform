module "platform" {
  source = "../../modules/platform"

  environment                = "dev"
  location                   = var.location
  name_suffix                = var.name_suffix
  tenant_id                  = var.tenant_id
  address_space              = "10.10.0.0/16"
  authorized_ip_ranges       = var.authorized_ip_ranges
  alert_emails               = var.alert_emails
  aks_admin_group_object_ids = var.aks_admin_group_object_ids

  # dev: barato. Control plane Free, 1 nó de sistema, pool de apps em Spot
  aks_sku_tier       = "Free"
  system_min_count   = 1
  system_max_count   = 2
  apps_min_count     = 0
  apps_max_count     = 3
  apps_spot          = true
  log_daily_quota_gb = 2

  monthly_budget    = 300
  budget_start_date = var.budget_start_date
}
