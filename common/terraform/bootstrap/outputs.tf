output "tfstate_bucket" {
  description = "Bucket that stores Terraform state for all layers."
  value       = google_storage_bucket.tfstate.name
}
