# Executado uma vez, localmente, por quem administra a assinatura.
# Cria: estado remoto do Terraform + identidade do GitHub Actions via OIDC (sem client secret).
terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id     = var.subscription_id
  storage_use_azuread = true
}

data "azurerm_subscription" "current" {}

resource "azurerm_resource_group" "tfstate" {
  name     = "rg-tfstate"
  location = var.location
}

resource "azurerm_storage_account" "tfstate" {
  name                            = "sttfstate${var.name_suffix}"
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "ZRS"
  min_tls_version                 = "TLS1_2"
  shared_access_key_enabled       = false
  allow_nested_items_to_be_public = false
  default_to_oauth_authentication = true

  # Estado acessível só pelos IPs liberados (operador / runner). Runners hospedados
  # do GitHub mudam de IP: em produção, use runner self-hosted dentro da VNet.
  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
    ip_rules       = var.state_allowed_ip_ranges
  }

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

resource "azuread_application" "github" {
  display_name = "github-actions-${var.github_repository_name}"
}

resource "azuread_service_principal" "github" {
  client_id = azuread_application.github.client_id
}

# Um federated credential por GitHub Environment: só jobs desse environment recebem token
resource "azuread_application_federated_identity_credential" "env" {
  for_each       = toset(["dev", "prod"])
  application_id = azuread_application.github.id
  display_name   = "github-${each.key}"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "repo:${var.github_owner}/${var.github_repository_name}:environment:${each.key}"
}

resource "azurerm_role_assignment" "github_contributor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.github.object_id
}

# Necessário para os role assignments (AcrPull, Key Vault Secrets User) criados pela plataforma
resource "azurerm_role_assignment" "github_rbac_admin" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azuread_service_principal.github.object_id
}

resource "azurerm_role_assignment" "github_state" {
  scope                = azurerm_storage_account.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.github.object_id
}

variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "brazilsouth"
}

variable "name_suffix" {
  type = string
}

variable "state_allowed_ip_ranges" {
  description = "IPs (sem /32) liberados no firewall do Storage do estado."
  type        = list(string)
  default     = []
}

variable "github_owner" {
  type    = string
  default = "Ds411225"
}

variable "github_repository_name" {
  type    = string
  default = "azure-aks-platform"
}

output "azure_client_id" {
  description = "Vai na variável AZURE_CLIENT_ID do repositório no GitHub."
  value       = azuread_application.github.client_id
}

output "state_storage_account" {
  value = azurerm_storage_account.tfstate.name
}
