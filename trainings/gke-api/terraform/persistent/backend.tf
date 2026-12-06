# The bucket is passed at init time: terraform init -backend-config=backend.tfbackend
terraform {
  backend "gcs" {
    # TODO: rename to trainings/gke-api/... (the directory was renamed from
    # 01-gke-api); the state object must be copied to the new prefix first.
    prefix = "trainings/01-gke-api/persistent"
  }
}
