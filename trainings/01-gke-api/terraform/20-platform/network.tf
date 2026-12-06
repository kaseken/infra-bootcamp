# Ephemeral layer: created by `make up` and destroyed by `make down`.

resource "google_compute_network" "main" {
  name                    = "gke-api"
  auto_create_subnetworks = false
}

# Nodes get addresses from the primary range; Pods and Services from the
# secondary ranges (VPC-native cluster).
resource "google_compute_subnetwork" "gke" {
  name          = "gke-api-${var.region}"
  network       = google_compute_network.main.id
  region        = var.region
  ip_cidr_range = "10.0.0.0/20"

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.16.0.0/14"
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.20.0.0/20"
  }

  # Lets nodes without external IPs reach Google APIs directly.
  private_ip_google_access = true
}

# Nodes have no external IPs. Outbound traffic to the internet (e.g. pulling
# public images) goes through Cloud NAT.
resource "google_compute_router" "main" {
  name    = "gke-api-${var.region}"
  network = google_compute_network.main.id
  region  = var.region
}

resource "google_compute_router_nat" "main" {
  name                               = "gke-api-${var.region}"
  router                             = google_compute_router.main.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
