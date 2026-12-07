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

variable "database_tier" {
  description = "Cloud SQL machine tier. The default is a small shared-core instance for disposable training, without an availability SLA."
  type        = string
  default     = "db-f1-micro"
}

variable "dns_zone_name" {
  description = "Shared Cloud DNS zone (created in common/terraform/persistent) for training records."
  type        = string
  default     = "lab"
}

variable "api_host_label" {
  description = "Host label of the API inside the shared zone (e.g. api -> api.<zone domain>)."
  type        = string
  default     = "api"
}

variable "gitops_repo_url" {
  description = "Git repository that Argo CD syncs from."
  type        = string
  default     = "https://github.com/kaseken/infra-bootcamp.git"
}

variable "gitops_revision" {
  description = "Branch, tag or commit that Argo CD syncs (set by the Makefile)."
  type        = string
}

variable "gitops_path" {
  description = "Directory of Kubernetes manifests in the repository."
  type        = string
  default     = "trainings/gke-api/k8s"
}
