resource "google_project_service" "artifactregistry" {
  service = "artifactregistry.googleapis.com"

  # Other layers may depend on this API, so never disable it on destroy.
  disable_on_destroy = false
}

# Container images of all trainings, e.g. images/gke-api/app.
resource "google_artifact_registry_repository" "images" {
  repository_id = "images"
  location      = var.region
  format        = "DOCKER"
  description   = "Container images built by the trainings' GitHub Actions workflows"

  # Tags are commit SHAs; a pushed tag never points to another image.
  docker_config {
    immutable_tags = true
  }

  cleanup_policies {
    id     = "keep-recent"
    action = "KEEP"
    most_recent_versions {
      keep_count = 10
    }
  }

  cleanup_policies {
    id     = "delete-old"
    action = "DELETE"
    condition {
      older_than = "2592000s" # 30 days
    }
  }

  depends_on = [google_project_service.artifactregistry]
}

# The image-builder service account (created in kaseken-org's terraform/admin)
# is used by the trainings' image workflows (such as gke-api-build-image.yml)
# and may only push to this repository.
resource "google_artifact_registry_repository_iam_member" "image_builder" {
  repository = google_artifact_registry_repository.images.name
  location   = google_artifact_registry_repository.images.location
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:image-builder@${var.project_id}.iam.gserviceaccount.com"
}
