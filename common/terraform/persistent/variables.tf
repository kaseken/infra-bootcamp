variable "project_id" {
  description = "Google Cloud project ID shared by all trainings."
  type        = string
}

variable "region" {
  description = "Default region for shared resources."
  type        = string
  default     = "asia-northeast1"
}

variable "dns_domain" {
  description = "Subdomain delegated to Cloud DNS for all trainings (e.g. lab.example.com)."
  type        = string
}
