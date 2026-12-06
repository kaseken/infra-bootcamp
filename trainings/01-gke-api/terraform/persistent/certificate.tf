data "google_dns_managed_zone" "lab" {
  name = var.dns_zone_name
}

locals {
  api_hostname = "${var.api_host_label}.${trimsuffix(data.google_dns_managed_zone.lab.dns_name, ".")}"
}

# Prove domain ownership with a DNS record so the certificate can be issued
# before (and independently of) any load balancer.
resource "google_certificate_manager_dns_authorization" "api" {
  name   = "api"
  domain = local.api_hostname

  depends_on = [google_project_service.this]
}

resource "google_dns_record_set" "api_acme_challenge" {
  managed_zone = data.google_dns_managed_zone.lab.name
  name         = google_certificate_manager_dns_authorization.api.dns_resource_record[0].name
  type         = google_certificate_manager_dns_authorization.api.dns_resource_record[0].type
  ttl          = 300
  rrdatas      = [google_certificate_manager_dns_authorization.api.dns_resource_record[0].data]
}

# Google-managed certificate, renewed automatically. It is kept across
# `make up` / `make down` so HTTPS works right after the cluster comes up.
resource "google_certificate_manager_certificate" "api" {
  name = "api"

  managed {
    domains            = [local.api_hostname]
    dns_authorizations = [google_certificate_manager_dns_authorization.api.id]
  }
}

# Referenced by the Gateway in the ephemeral layer.
resource "google_certificate_manager_certificate_map" "api" {
  name = "api"
}

resource "google_certificate_manager_certificate_map_entry" "api" {
  name         = "api"
  map          = google_certificate_manager_certificate_map.api.name
  hostname     = local.api_hostname
  certificates = [google_certificate_manager_certificate.api.id]
}
