data "google_dns_managed_zone" "lab" {
  name = var.dns_zone_name
}

# Public IP of the load balancer that the Gateway creates. Reserved per
# environment, so it changes on every `make up` and the DNS record follows it.
resource "google_compute_global_address" "api" {
  name = "api"
}

resource "google_dns_record_set" "api" {
  managed_zone = data.google_dns_managed_zone.lab.name
  name         = "${var.api_host_label}.${data.google_dns_managed_zone.lab.dns_name}"
  type         = "A"
  ttl          = 300
  rrdatas      = [google_compute_global_address.api.address]
}
