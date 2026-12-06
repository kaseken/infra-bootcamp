variable "project_id" {
  description = "Google Cloud project ID shared by all trainings."
  type        = string
}

variable "region" {
  description = "Region for this training."
  type        = string
  default     = "asia-northeast1"
}

variable "zone" {
  description = "Zone of the (zonal) GKE cluster."
  type        = string
  default     = "asia-northeast1-a"
}

variable "node_count" {
  description = "Number of GKE nodes."
  type        = number
  default     = 2
}

variable "machine_type" {
  description = "Machine type of GKE nodes."
  type        = string
  default     = "e2-standard-2"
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
