variable "name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "tenant_id" {
  description = "Tenant do Entra ID usado no Azure RBAC do cluster."
  type        = string
}

variable "admin_group_object_ids" {
  description = "Grupos do Entra ID com acesso de administrador ao cluster."
  type        = list(string)
  default     = []
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes (null = padrão da região)."
  type        = string
  default     = null
}

variable "sku_tier" {
  description = "Free (dev) ou Standard (SLA de 99,95% no control plane)."
  type        = string
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier deve ser Free, Standard ou Premium."
  }
}

variable "subnet_id" {
  type = string
}

variable "zones" {
  type    = list(string)
  default = ["1", "2", "3"]
}

variable "authorized_ip_ranges" {
  description = "Faixas de IP que podem acessar a API do Kubernetes."
  type        = list(string)
}

variable "system_vm_size" {
  type    = string
  default = "Standard_D4ds_v5"
}

variable "system_min_count" {
  type    = number
  default = 2
}

variable "system_max_count" {
  type    = number
  default = 3
}

variable "apps_vm_size" {
  type    = string
  default = "Standard_D4ds_v5"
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
  description = "Usa VMs Spot no pool de aplicações (até ~90% mais barato; ideal para dev)."
  type        = bool
  default     = false
}

variable "pod_cidr" {
  type    = string
  default = "192.168.0.0/16"
}

variable "service_cidr" {
  type    = string
  default = "172.16.0.0/16"
}

variable "log_analytics_workspace_id" {
  type = string
}

variable "action_group_id" {
  type = string
}

variable "cpu_alert_threshold" {
  type    = number
  default = 80
}

variable "tags" {
  type    = map(string)
  default = {}
}
