variable "project" {
  type    = string
  default = "platform"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment deve ser dev ou prod."
  }
}

variable "location" {
  type    = string
  default = "brazilsouth"
}

variable "name_suffix" {
  description = "Sufixo curto para nomes globais (ACR e Key Vault)."
  type        = string
}

variable "tenant_id" {
  type = string
}

variable "address_space" {
  type = string
}

variable "authorized_ip_ranges" {
  type = list(string)
}

variable "aks_admin_group_object_ids" {
  type    = list(string)
  default = []
}

variable "aks_sku_tier" {
  type    = string
  default = "Free"
}

variable "system_min_count" {
  type    = number
  default = 2
}

variable "system_max_count" {
  type    = number
  default = 3
}

variable "apps_min_count" {
  type    = number
  default = 1
}

variable "apps_max_count" {
  type    = number
  default = 5
}

variable "apps_spot" {
  type    = bool
  default = false
}

variable "log_retention_in_days" {
  type    = number
  default = 30
}

variable "log_daily_quota_gb" {
  type    = number
  default = 5
}

variable "alert_emails" {
  type = list(string)
}

variable "monthly_budget" {
  description = "Orçamento mensal do resource group (moeda da assinatura)."
  type        = number
}

variable "budget_start_date" {
  description = "Primeiro dia do mês, formato RFC3339 (ex.: 2027-01-01T00:00:00Z)."
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
