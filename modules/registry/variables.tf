variable "name" {
  description = "Nome globalmente único do ACR (só letras e números)."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.name))
    error_message = "O nome do ACR deve ter 5 a 50 caracteres alfanuméricos."
  }
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "kubelet_object_id" {
  type = string
}

variable "vnet_id" {
  type = string
}

variable "private_endpoints_subnet_id" {
  type = string
}

variable "public_network_access_enabled" {
  description = "Mantenha true enquanto o CI roda em runners hospedados pelo GitHub."
  type        = bool
  default     = true
}

variable "zone_redundancy_enabled" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
