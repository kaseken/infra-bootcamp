output "api_hostname" {
  description = "Public hostname of the API."
  value       = trimsuffix(google_dns_record_set.api.name, ".")
}

output "api_address_name" {
  description = "Name of the global address to attach to the Gateway."
  value       = google_compute_global_address.api.name
}
