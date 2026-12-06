output "dns_zone_name" {
  description = "Cloud DNS managed zone name for training records."
  value       = google_dns_managed_zone.lab.name
}

output "dns_domain" {
  description = "Delegated subdomain (without trailing dot)."
  value       = trimsuffix(google_dns_managed_zone.lab.dns_name, ".")
}

output "dns_name_servers" {
  description = "Name servers to register as NS records in the parent zone."
  value       = google_dns_managed_zone.lab.name_servers
}

output "dns_ds_record" {
  description = "DS record to register in the parent zone for DNSSEC."
  value       = data.google_dns_keys.lab.key_signing_keys[0].ds_record
}
