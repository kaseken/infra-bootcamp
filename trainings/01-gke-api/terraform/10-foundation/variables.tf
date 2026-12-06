variable "project_id" {
  description = "Google Cloud project ID shared by all trainings."
  type        = string
}

variable "region" {
  description = "Default region for this training."
  type        = string
  default     = "asia-northeast1"
}

variable "dns_zone_name" {
  description = "Shared Cloud DNS zone (created in common/terraform/foundation) for training records."
  type        = string
  default     = "lab"
}

variable "api_host_label" {
  description = "Host label of the API inside the shared zone (e.g. api -> api.<zone domain>)."
  type        = string
  default     = "api"
}
