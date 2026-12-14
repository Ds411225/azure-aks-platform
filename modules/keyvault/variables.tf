variable "name" {
  description = "Nome globalmente único do Key Vault (3 a 24 caracteres)."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$", var.name))
    error_message = "Nome inválido para Key Vault."
  }
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "tenant_id" {
  type = string
}

variable "vnet_id" {
  type = string
}

variable "private_endpoints_subnet_id" {
  type = string
}

variable "log_analytics_workspace_id" {
  type = string
}

variable "allowed_ip_ranges" {
  description = "IPs liberados no firewall do Key Vault (ex.: IP do operador)."
  type        = list(string)
  default     = []
}

variable "public_network_access_enabled" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
