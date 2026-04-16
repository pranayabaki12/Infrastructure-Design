# ------------------------------------------------------------------------------
# MONITORING MODULE - VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "service_name" {
  description = "Name of the service for monitoring resources"
  type        = string
}

variable "cloud_run_service_name" {
  description = "Cloud Run service name for filtering metrics"
  type        = string
}

variable "service_domain" {
  description = "Domain name for uptime checks"
  type        = string
}

# Health check paths
variable "health_check_path" {
  description = "Path for health check endpoint"
  type        = string
  default     = "/actuator/health"
}

variable "api_ping_path" {
  description = "Path for API ping endpoint (optional)"
  type        = string
  default     = ""
}

# Notification channels
variable "alert_email_addresses" {
  description = "List of email addresses for alerts"
  type        = list(string)
  default     = []
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for alerts"
  type        = string
  default     = ""
  sensitive   = true
}

variable "slack_channel_name" {
  description = "Slack channel name for alerts"
  type        = string
  default     = "#alerts"
}

# Alert thresholds
variable "error_rate_threshold" {
  description = "Error rate threshold percentage for alerts"
  type        = number
  default     = 5
}

variable "latency_threshold_ms" {
  description = "P95 latency threshold in milliseconds for alerts"
  type        = number
  default     = 2000
}

variable "instance_count_threshold" {
  description = "Instance count threshold for alerts"
  type        = number
  default     = 8
}

# Log-based metrics
variable "slow_request_threshold_ms" {
  description = "Threshold in milliseconds for slow request logging"
  type        = number
  default     = 1000
}

variable "enable_auth_metrics" {
  description = "Enable authentication failure metrics"
  type        = bool
  default     = true
}
