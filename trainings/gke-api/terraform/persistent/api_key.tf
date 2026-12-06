data "google_project" "this" {}

# Shared API key that clients send in X-API-Key. Only the secret is managed
# here; its value is added by hand (Secret Manager > gke-api-key > New version)
# so that it never appears in Terraform state.
resource "google_secret_manager_secret" "api_key" {
  secret_id = "gke-api-key"

  replication {
    auto {}
  }

  depends_on = [google_project_service.this]
}

# The API Pods (Kubernetes service account api/api) read the key through the
# GKE Secret Manager add-on, which authenticates as the Pod's identity.
resource "google_secret_manager_secret_iam_member" "api_key_pods" {
  secret_id = google_secret_manager_secret.api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "principal://iam.googleapis.com/projects/${data.google_project.this.number}/locations/global/workloadIdentityPools/${var.project_id}.svc.id.goog/subject/ns/api/sa/api"
}
