# ------------------------------------------------------------------------------
# QA ENVIRONMENT - TERRAFORM VARIABLES
# ------------------------------------------------------------------------------

project_id     = "your-gcp-project-qa"
region         = "us-central1"
project_prefix = "sync-service-qa"
service_name   = "sync-service"

# Container image
container_image = "gcr.io/your-gcp-project-qa/sync-service:latest"

# Alerting - optional for QA
alert_email_addresses = ["dev-team@example.com"]

labels = {
  environment = "qa"
  service     = "sync-service"
  managed_by  = "terraform"
}
