output "client_id" {
  description = "Vai na anotação azure.workload.identity/client-id do ServiceAccount."
  value       = azurerm_user_assigned_identity.this.client_id
}
