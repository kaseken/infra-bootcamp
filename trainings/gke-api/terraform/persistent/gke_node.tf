# Identity of GKE nodes. Kept in the persistent layer so the cluster can be
# recreated with the same identity and permissions.
resource "google_service_account" "gke_node" {
  account_id   = "gke-node"
  display_name = "GKE nodes (gke-api)"

  depends_on = [google_project_service.this]
}

# Minimum role for nodes to write logs and metrics.
resource "google_project_iam_member" "gke_node_default" {
  project = var.project_id
  role    = "roles/container.defaultNodeServiceAccount"
  member  = google_service_account.gke_node.member
}

# Lets nodes pull images from the shared repository (common/terraform/persistent).
resource "google_artifact_registry_repository_iam_member" "gke_node_images" {
  repository = "images"
  location   = var.region
  role       = "roles/artifactregistry.reader"
  member     = google_service_account.gke_node.member
}
