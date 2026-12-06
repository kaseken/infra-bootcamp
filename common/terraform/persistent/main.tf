# Public zone shared by all trainings. Each training adds its own records here.
# The parent zone must delegate this subdomain with the `dns_name_servers` (NS)
# and `dns_ds_record` (DS) outputs.
resource "google_dns_managed_zone" "lab" {
  name        = "lab"
  dns_name    = "${var.dns_domain}."
  description = "Shared zone for training endpoints"
  visibility  = "public"

  dnssec_config {
    state = "on"
  }

  # Recreating the zone changes its name servers and keys, which breaks the
  # delegation in the parent zone.
  lifecycle {
    prevent_destroy = true
  }
}

data "google_dns_keys" "lab" {
  managed_zone = google_dns_managed_zone.lab.id
}
