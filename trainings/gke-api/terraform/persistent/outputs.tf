output "api_hostname" {
  description = "Public hostname of the API."
  value       = local.api_hostname
}

output "certificate_map_name" {
  description = "Certificate map to attach to the Gateway."
  value       = google_certificate_manager_certificate_map.api.name
}

output "gke_node_service_account" {
  description = "Service account for GKE nodes."
  value       = google_service_account.gke_node.email
}
