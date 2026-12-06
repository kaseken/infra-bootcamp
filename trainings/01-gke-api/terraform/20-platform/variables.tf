variable "project_id" {
  description = "Google Cloud project ID shared by all trainings."
  type        = string
}

variable "region" {
  description = "Region for this training."
  type        = string
  default     = "asia-northeast1"
}
