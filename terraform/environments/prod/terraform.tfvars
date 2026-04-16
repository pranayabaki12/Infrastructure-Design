# ------------------------------------------------------------------------------
# PRODUCTION ENVIRONMENT - TERRAFORM VARIABLES
# Update these values for your production environment
# ------------------------------------------------------------------------------

project_id     = "your-gcp-project-prod"
region         = "us-central1"
project_prefix = "sync-service-prod"
service_name   = "sync-service"

# Container image - typically set by CI/CD
container_image = "gcr.io/your-gcp-project-prod/sync-service:latest"

# SSL domains
ssl_domains    = ["api.example.com"]
service_domain = "api.example.com"

# Alerting
alert_email_addresses = ["oncall@example.com", "devops@example.com"]
# slack_webhook_url = "https://hooks.slack.com/services/xxx/yyy/zzz"

labels = {
  environment = "prod"
  service     = "sync-service"
  team        = "backend"
  cost_center = "engineering"
  managed_by  = "terraform"
}
