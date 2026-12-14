variable "name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "retention_in_days" {
  description = "Retenção dos logs (30 a 730 dias)."
  type        = number
  default     = 30
}

variable "daily_quota_gb" {
  description = "Teto diário de ingestão (FinOps). -1 = sem limite."
  type        = number
  default     = 5
}

variable "alert_emails" {
  description = "E-mails que recebem os alertas."
  type        = list(string)
  default     = []
}

variable "tags" {
  type    = map(string)
  default = {}
}
