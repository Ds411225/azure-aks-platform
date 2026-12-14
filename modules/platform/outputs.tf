output "resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "aks_cluster_name" {
  value = module.aks.cluster_name
}

output "acr_login_server" {
  value = module.registry.login_server
}

output "key_vault_name" {
  value = module.keyvault.name
}

output "api_workload_identity_client_id" {
  value = module.api_identity.client_id
}
