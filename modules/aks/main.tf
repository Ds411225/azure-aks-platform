resource "azurerm_kubernetes_cluster" "this" {
  name                = "aks-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = "aks-${var.name}"
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  tags                = var.tags

  # Identidade gerenciada, sem service principal com segredo
  identity {
    type = "SystemAssigned"
  }

  # Entra ID + Azure RBAC; contas locais (admin kubeconfig) desabilitadas
  local_account_disabled = true
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    tenant_id              = var.tenant_id
    admin_group_object_ids = var.admin_group_object_ids
  }

  # Workload Identity: pods trocam token OIDC por token do Entra ID (sem segredos)
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Patches automáticos de Kubernetes e da imagem dos nós
  automatic_upgrade_channel = "patch"
  node_os_upgrade_channel   = "NodeImage"

  azure_policy_enabled         = true
  image_cleaner_enabled        = true
  image_cleaner_interval_hours = 48
  run_command_enabled          = false

  api_server_access_profile {
    authorized_ip_ranges = var.authorized_ip_ranges
  }

  default_node_pool {
    name                         = "system"
    vm_size                      = var.system_vm_size
    vnet_subnet_id               = var.subnet_id
    zones                        = var.zones
    auto_scaling_enabled         = true
    min_count                    = var.system_min_count
    max_count                    = var.system_max_count
    os_disk_type                 = "Ephemeral"
    os_disk_size_gb              = 64
    only_critical_addons_enabled = true
    temporary_name_for_rotation  = "systemtmp"

    upgrade_settings {
      max_surge = "33%"
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    load_balancer_sku   = "standard"
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = cidrhost(var.service_cidr, 10)
  }

  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  oms_agent {
    log_analytics_workspace_id      = var.log_analytics_workspace_id
    msi_auth_for_monitoring_enabled = true
  }

  lifecycle {
    ignore_changes = [default_node_pool[0].node_count, kubernetes_version]
  }
}

resource "azurerm_kubernetes_cluster_node_pool" "apps" {
  name                  = "apps"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.this.id
  vm_size               = var.apps_vm_size
  vnet_subnet_id        = var.subnet_id
  zones                 = var.zones
  mode                  = "User"
  auto_scaling_enabled  = true
  min_count             = var.apps_min_count
  max_count             = var.apps_max_count
  os_disk_type          = "Ephemeral"
  os_disk_size_gb       = 64
  priority              = var.apps_spot ? "Spot" : "Regular"
  eviction_policy       = var.apps_spot ? "Delete" : null
  spot_max_price        = var.apps_spot ? -1 : null
  node_labels           = { "workload" = "apps" }
  node_taints           = var.apps_spot ? ["kubernetes.azure.com/scalesetpriority=spot:NoSchedule"] : []
  tags                  = var.tags

  lifecycle {
    ignore_changes = [node_count]
  }
}

# Logs do control plane (auditoria) no Log Analytics
resource "azurerm_monitor_diagnostic_setting" "aks" {
  name                       = "diag-aks-${var.name}"
  target_resource_id         = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "kube-audit-admin"
  }

  enabled_log {
    category = "kube-apiserver"
  }

  enabled_log {
    category = "guard"
  }
}

# Alerta: CPU média dos nós acima do limite
resource "azurerm_monitor_metric_alert" "node_cpu" {
  name                = "alert-aks-node-cpu-${var.name}"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_kubernetes_cluster.this.id]
  description         = "CPU média dos nós acima de ${var.cpu_alert_threshold}% por 15 minutos."
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.ContainerService/managedClusters"
    metric_name      = "node_cpu_usage_percentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = var.cpu_alert_threshold
  }

  action {
    action_group_id = var.action_group_id
  }
}
