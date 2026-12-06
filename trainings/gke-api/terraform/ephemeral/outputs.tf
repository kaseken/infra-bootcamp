output "api_hostname" {
  description = "Public hostname of the API."
  value       = trimsuffix(google_dns_record_set.api.name, ".")
}

output "api_address_name" {
  description = "Name of the global address to attach to the Gateway."
  value       = google_compute_global_address.api.name
}

output "database_connection_name" {
  description = "Cloud SQL connection name used by Cloud SQL Auth Proxy."
  value       = google_sql_database_instance.main.connection_name
}

output "database_name" {
  description = "PostgreSQL database used by the API."
  value       = google_sql_database.app.name
}
