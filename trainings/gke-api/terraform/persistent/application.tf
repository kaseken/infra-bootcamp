# Stable identities; their database users and Kubernetes bindings are ephemeral.
locals {
  application_accounts = {
    api      = "gke-api"
    migrator = "gke-api-migrator"
  }
  database_roles = {
    client = "roles/cloudsql.client"
    login  = "roles/cloudsql.instanceUser"
  }
}

resource "google_service_account" "application" {
  for_each = local.application_accounts

  account_id   = each.value
  display_name = "gke-api ${each.key}"

  depends_on = [google_project_service.this]
}

resource "google_project_iam_member" "application_database" {
  for_each = {
    for pair in setproduct(keys(local.application_accounts), keys(local.database_roles)) :
    "${pair[0]}-${pair[1]}" => { account = pair[0], role = pair[1] }
  }

  project = var.project_id
  role    = local.database_roles[each.value.role]
  member  = google_service_account.application[each.value.account].member

  condition {
    title       = "gke-api-database-only"
    description = "Only the disposable gke-api Cloud SQL instance."
    expression  = "resource.name == 'projects/${var.project_id}/instances/gke-api' && resource.type == 'sqladmin.googleapis.com/Instance'"
  }
}
