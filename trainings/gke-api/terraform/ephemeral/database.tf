# Private services access connects this VPC to Google's service network.
# Keep the range name and CIDR stable across up/down cycles.
resource "google_compute_global_address" "database" {
  name          = "gke-api-database"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = "10.32.0.0"
  prefix_length = 16
  network       = google_compute_network.main.id
}

resource "google_service_networking_connection" "database" {
  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.database.name]

  # Cloud SQL may keep producer-side resources for up to four days after
  # deletion. If deleting the connection is blocked, remove its VPC peering
  # so that this disposable network can still be destroyed. The instance
  # depends on this resource and must be deleted first.
  deletion_policy = "REMOVE_PEERING"
}

resource "google_sql_database_instance" "main" {
  name             = "gke-api"
  region           = var.region
  database_version = "POSTGRES_18"

  # Instance names can now be reused immediately after deletion. No random
  # provider or name suffix is needed for repeated up/down cycles.
  deletion_protection = false

  settings {
    edition           = "ENTERPRISE"
    tier              = var.database_tier
    availability_type = "ZONAL"
    disk_type         = "PD_SSD"
    disk_size         = 10
    disk_autoresize   = false

    deletion_protection_enabled = false

    location_preference {
      zone = var.zone
    }

    ip_configuration {
      ipv4_enabled       = false
      private_network    = google_compute_network.main.id
      allocated_ip_range = google_compute_global_address.database.name
      ssl_mode           = "ENCRYPTED_ONLY"
    }

    # Prepare for passwordless login through Cloud SQL Auth Proxy. The
    # application's identity and database user are added in the next step.
    database_flags {
      name  = "cloudsql.iam_authentication"
      value = "on"
    }

    # Data is disposable: do not retain backups or PITR logs after training.
    backup_configuration {
      enabled                        = false
      point_in_time_recovery_enabled = false
    }
  }

  # Referencing the VPC alone does not wait for private services access.
  depends_on = [google_service_networking_connection.database]
}

resource "google_sql_database" "app" {
  name     = "app"
  instance = google_sql_database_instance.main.name
}
