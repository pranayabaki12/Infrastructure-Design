# ------------------------------------------------------------------------------
# CLOUD RUN MODULE - OUTPUTS
# ------------------------------------------------------------------------------

output "service_id" {
  description = "Cloud Run service ID"
  value       = google_cloud_run_v2_service.service.id
}

output "service_name" {
  description = "Cloud Run service name"
  value       = google_cloud_run_v2_service.service.name
}

output "service_uri" {
  description = "Cloud Run service URI"
  value       = google_cloud_run_v2_service.service.uri
}

output "service_account_email" {
  description = "Service account email used by Cloud Run"
  value       = google_service_account.cloud_run_sa.email
}

output "service_account_id" {
  description = "Service account ID"
  value       = google_service_account.cloud_run_sa.id
}

output "latest_revision" {
  description = "Latest revision name"
  value       = google_cloud_run_v2_service.service.latest_ready_revision
}

output "observed_generation" {
  description = "Observed generation of the service"
  value       = google_cloud_run_v2_service.service.observed_generation
}
