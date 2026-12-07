# The bucket is passed at init time: terraform init -backend-config=backend.tfbackend
terraform {
  backend "gcs" {
    prefix = "trainings/gke-api/persistent"
  }
}
