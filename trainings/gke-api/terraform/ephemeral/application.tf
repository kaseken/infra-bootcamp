locals {
  application_accounts = {
    api      = "gke-api"
    migrator = "gke-api-migrator"
  }
}

data "google_service_account" "application" {
  for_each   = local.application_accounts
  account_id = each.value
}

resource "google_service_account_iam_member" "application_workload_identity" {
  for_each = local.application_accounts

  service_account_id = data.google_service_account.application[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[api/${each.key}]"

  depends_on = [google_container_cluster.main]
}

resource "google_sql_user" "application" {
  for_each = local.application_accounts

  instance = google_sql_database_instance.main.name
  name     = trimsuffix(data.google_service_account.application[each.key].email, ".gserviceaccount.com")
  type     = "CLOUD_IAM_SERVICE_ACCOUNT"

  # Only the short-lived migration Job gets DDL privileges. The API's SQL
  # privileges are granted by that Job after it has created the app schema.
  database_roles = each.key == "migrator" ? ["cloudsqlsuperuser"] : []

  # The migrator owns schema objects. Users disappear with the instance;
  # dropping them first would fail while those owned objects still exist.
  deletion_policy = "ABANDON"
}

# A local chart supplies prerequisites before Argo CD runs its PreSync Job.
# Helm owns these objects, so an application sync does not recreate its KSAs.
resource "helm_release" "application_bootstrap" {
  name             = "application-bootstrap"
  namespace        = "api"
  create_namespace = true
  chart            = "${path.module}/../../helm/application-bootstrap"
  wait             = true

  values = [yamlencode({
    accounts = {
      for key, account in data.google_service_account.application : key => account.email
    }
    database = {
      connectionName = google_sql_database_instance.main.connection_name
      name           = google_sql_database.app.name
      user           = google_sql_user.application["api"].name
      migrator       = google_sql_user.application["migrator"].name
    }
  })]

  depends_on = [
    google_container_node_pool.main,
    google_service_account_iam_member.application_workload_identity,
  ]
}
