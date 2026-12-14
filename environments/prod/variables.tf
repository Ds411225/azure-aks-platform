variable "subscription_id" {
  type = string
}

variable "tenant_id" {
  type = string
}

variable "location" {
  type    = string
  default = "brazilsouth"
}

variable "name_suffix" {
  type = string
}

variable "authorized_ip_ranges" {
  type = list(string)
}

variable "alert_emails" {
  type = list(string)
}

variable "aks_admin_group_object_ids" {
  type    = list(string)
  default = []
}

variable "budget_start_date" {
  type    = string
  default = "2027-01-01T00:00:00Z"
}
