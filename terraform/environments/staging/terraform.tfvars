# ------------------------------------------------------------------------------
# STAGING ENVIRONMENT - TERRAFORM VARIABLES
# ------------------------------------------------------------------------------

project_id     = "your-gcp-project-staging"
region         = "us-central1"
project_prefix = "sync-service-staging"
service_name   = "sync-service"

container_image = "gcr.io/your-gcp-project-staging/sync-service:latest"

ssl_domains    = ["staging.api.example.com"]
service_domain = "staging.api.example.com"

alert_email_addresses = ["dev-team@example.com"]

labels = {
  environment = "staging"
  service     = "sync-service"
  managed_by  = "terraform"
}
