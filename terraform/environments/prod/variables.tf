# ------------------------------------------------------------------------------
# PRODUCTION ENVIRONMENT VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "project_prefix" {
  description = "Prefix for resource naming"
  type        = string
  default     = "sync-service-prod"
}

variable "service_name" {
  description = "Name of the Cloud Run service"
  type        = string
  default     = "sync-service"
}

variable "container_image" {
  description = "Container image to deploy"
  type        = string
}

variable "ssl_domains" {
  description = "Domains for SSL certificate"
  type        = list(string)
}

variable "service_domain" {
  description = "Main service domain for monitoring"
  type        = string
}

variable "alert_email_addresses" {
  description = "Email addresses for alerts"
  type        = list(string)
  default     = []
}

variable "slack_webhook_url" {
  description = "Slack webhook URL"
  type        = string
  default     = ""
  sensitive   = true
}

variable "labels" {
  description = "Labels to apply to resources"
  type        = map(string)
  default = {
    environment = "prod"
    service     = "sync-service"
    managed_by  = "terraform"
  }
}
