# APIs used by the shared (common) layers. Training-specific APIs are enabled
# in each training's own Terraform.
resource "google_project_service" "this" {
  for_each = toset([
    "storage.googleapis.com",
    "dns.googleapis.com",
    # Required by callers whose identity lives in this project (e.g. the CI
    # service account), as API usage is attributed to their own project.
    "cloudresourcemanager.googleapis.com",
  ])

  service = each.value

  # Other layers may depend on these APIs, so never disable them on destroy.
  disable_on_destroy = false
}

# Remote state for every Terraform layer in this repository.
resource "google_storage_bucket" "tfstate" {
  name     = "${var.project_id}-tfstate"
  location = var.region

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  # Keep old state versions for recovery, but not forever.
  lifecycle_rule {
    condition {
      num_newer_versions = 10
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  lifecycle {
    prevent_destroy = true
  }

  depends_on = [google_project_service.this]
}
