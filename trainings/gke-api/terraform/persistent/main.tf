# APIs used only by this training. Shared APIs are enabled in common/.
resource "google_project_service" "this" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
    "certificatemanager.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sqladmin.googleapis.com",
    "servicenetworking.googleapis.com",
    "secretmanager.googleapis.com",
  ])

  service = each.value

  # Other trainings may also use these APIs, so never disable them on destroy.
  disable_on_destroy = false
}
