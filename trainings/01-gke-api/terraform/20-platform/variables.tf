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
