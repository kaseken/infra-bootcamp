variable "project_id" {
  description = "Google Cloud project ID shared by all trainings."
  type        = string
}

variable "region" {
  description = "Default region for shared resources."
  type        = string
  default     = "asia-northeast1"
}
