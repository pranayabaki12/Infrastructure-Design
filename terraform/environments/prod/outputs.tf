# ------------------------------------------------------------------------------
# PRODUCTION ENVIRONMENT OUTPUTS
# ------------------------------------------------------------------------------

output "cloud_run_url" {
  description = "Cloud Run service URL"
  value       = module.cloud_run.service_uri
}

output "load_balancer_ip" {
  description = "Load balancer external IP"
  value       = module.load_balancer.external_ip
}

output "service_account_email" {
  description = "Cloud Run service account email"
  value       = module.cloud_run.service_account_email
}

output "vpc_connector_name" {
  description = "VPC connector name"
  value       = module.networking.connector_name
}

output "mongodb_secret_id" {
  description = "MongoDB URI secret ID"
  value       = module.secrets.mongodb_uri_secret_id
}

output "uptime_check_id" {
  description = "Uptime check ID"
  value       = module.monitoring.uptime_check_id
}
