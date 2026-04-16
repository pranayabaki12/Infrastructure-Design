# ------------------------------------------------------------------------------
# LOAD BALANCER MODULE - VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region where Cloud Run service is deployed"
  type        = string
}

variable "service_name" {
  description = "Name prefix for load balancer resources"
  type        = string
}

variable "cloud_run_service_name" {
  description = "Name of the Cloud Run service to route traffic to"
  type        = string
}

variable "lb_ip_address" {
  description = "Static IP address for load balancer"
  type        = string
}

# SSL Configuration
variable "enable_ssl" {
  description = "Enable HTTPS with managed SSL certificate"
  type        = bool
  default     = true
}

variable "ssl_domains" {
  description = "List of domains for SSL certificate"
  type        = list(string)
  default     = []
}

variable "enable_http_redirect" {
  description = "Enable HTTP to HTTPS redirect"
  type        = bool
  default     = true
}

# Backend Configuration
variable "backend_timeout" {
  description = "Backend timeout in seconds"
  type        = number
  default     = 300
}

variable "connection_draining_timeout" {
  description = "Connection draining timeout in seconds"
  type        = number
  default     = 60
}

# Logging
variable "enable_logging" {
  description = "Enable load balancer logging"
  type        = bool
  default     = true
}

variable "log_sample_rate" {
  description = "Sample rate for logging (0.0 to 1.0)"
  type        = number
  default     = 1.0
}

# Host rules and path matchers for advanced routing
variable "host_rules" {
  description = "Host rules for URL map"
  type = list(object({
    hosts        = list(string)
    path_matcher = string
  }))
  default = []
}

variable "path_matchers" {
  description = "Path matchers for URL map"
  type = list(object({
    name = string
    path_rules = list(object({
      paths = list(string)
    }))
  }))
  default = []
}
