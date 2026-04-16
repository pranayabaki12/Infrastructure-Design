# ------------------------------------------------------------------------------
# CLOUD RUN MODULE - IAM BINDINGS
# Grants necessary permissions to the Cloud Run service account
# ------------------------------------------------------------------------------

# Secret Manager access for secrets
resource "google_project_iam_member" "secret_accessor" {
  count   = var.enable_secret_manager_access ? 1 : 0
  project = var.project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# Cloud Logging write access
resource "google_project_iam_member" "log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# Cloud Trace agent access
resource "google_project_iam_member" "trace_agent" {
  count   = var.enable_tracing ? 1 : 0
  project = var.project_id
  role    = "roles/cloudtrace.agent"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# Cloud Monitoring metric writer
resource "google_project_iam_member" "metric_writer" {
  count   = var.enable_custom_metrics ? 1 : 0
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# Variables for IAM
variable "enable_secret_manager_access" {
  description = "Enable Secret Manager access for the service account"
  type        = bool
  default     = true
}

variable "enable_tracing" {
  description = "Enable Cloud Trace access"
  type        = bool
  default     = true
}

variable "enable_custom_metrics" {
  description = "Enable custom metrics writing"
  type        = bool
  default     = false
}
