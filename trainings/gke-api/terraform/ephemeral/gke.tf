# Created in the persistent layer.
data "google_service_account" "gke_node" {
  account_id = "gke-node"
}

resource "google_container_cluster" "main" {
  name     = "gke-api"
  location = var.zone

  network    = google_compute_network.main.id
  subnetwork = google_compute_subnetwork.gke.id

  # No default node pool: nodes are managed by the separate node pool below.

  # The cluster is recreated on every `make up`.
  deletion_protection = false

  release_channel {
    channel = "REGULAR"
  }

  # VPC-native: Pods and Services use the subnet's secondary ranges.
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Nodes have internal IPs only.
  private_cluster_config {
    enable_private_nodes = true
  }

  # The control plane is reachable only through its DNS endpoint, which
  # authorizes callers with IAM. The IP-based endpoints are disabled.
  control_plane_endpoints_config {
    dns_endpoint_config {
      allow_external_traffic = true
    }
    ip_endpoints_config {
      enabled = false
    }
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  gateway_api_config {
    channel = "CHANNEL_STANDARD"
  }

  # Mounts Secret Manager secrets (the API key) into Pods; re-reads them
  # periodically so a rotated key reaches running Pods.
  secret_manager_config {
    enabled = true
    rotation_config {
      enabled           = true
      rotation_interval = "120s"
    }
  }

  datapath_provider = "ADVANCED_DATAPATH" # GKE Dataplane V2
}

resource "google_container_node_pool" "main" {
  name       = "main"
  cluster    = google_container_cluster.main.id
  location   = var.zone
  node_count = var.node_count

  node_config {
    machine_type    = var.machine_type
    disk_type       = "pd-balanced"
    disk_size_gb    = 50
    service_account = data.google_service_account.gke_node.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]

    # Pods get Google credentials only through Workload Identity.
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}
