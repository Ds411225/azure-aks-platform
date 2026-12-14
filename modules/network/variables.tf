variable "name" {
  description = "Nome base (ex.: platform-dev)."
  type        = string
}

variable "location" {
  description = "Região do Azure."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group de destino."
  type        = string
}

variable "address_space" {
  description = "CIDR da VNet (ex.: 10.10.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.address_space, 0))
    error_message = "address_space precisa ser um CIDR válido."
  }
}

variable "tags" {
  description = "Tags aplicadas aos recursos."
  type        = map(string)
  default     = {}
}
