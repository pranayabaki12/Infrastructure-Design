# ------------------------------------------------------------------------------
# CLOUD RUN MODULE - VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP region for Cloud Run deployment"
  type        = string
}

variable "service_name" {
  description = "Name of the Cloud Run service"
  type        = string
}

variable "container_image" {
  description = "Container image to deploy"
  type        = string
}

variable "container_port" {
  description = "Port the container listens on"
  type        = number
  default     = 8080
}

# Scaling configuration
variable "min_instances" {
  description = "Minimum number of instances (0 for scale-to-zero)"
  type        = number
  default     = 0
}

variable "max_instances" {
  description = "Maximum number of instances"
  type        = number
  default     = 10
}

variable "concurrency" {
  description = "Maximum concurrent requests per instance"
  type        = number
  default     = 80
}

# Resource limits
variable "cpu_limit" {
  description = "CPU limit (e.g., '1', '2')"
  type        = string
  default     = "1"
}

variable "memory_limit" {
  description = "Memory limit (e.g., '512Mi', '1Gi')"
  type        = string
  default     = "1Gi"
}

variable "cpu_idle" {
  description = "Whether CPU should be throttled when idle"
  type        = bool
  default     = false
}

variable "startup_cpu_boost" {
  description = "Enable CPU boost during startup"
  type        = bool
  default     = true
}

variable "request_timeout" {
  description = "Request timeout in seconds"
  type        = number
  default     = 300
}

# VPC configuration
variable "vpc_connector_id" {
  description = "VPC Access Connector ID for private networking"
  type        = string
}

# Health check configuration
variable "health_check_path" {
  description = "Path for health check endpoint"
  type        = string
  default     = "/actuator/health/liveness"
}

variable "startup_probe_initial_delay" {
  description = "Initial delay for startup probe in seconds"
  type        = number
  default     = 10
}

variable "startup_probe_period" {
  description = "Period for startup probe checks in seconds"
  type        = number
  default     = 5
}

variable "startup_probe_failure_threshold" {
  description = "Failure threshold for startup probe"
  type        = number
  default     = 12
}

variable "startup_probe_timeout" {
  description = "Timeout for startup probe in seconds"
  type        = number
  default     = 5
}

variable "liveness_probe_period" {
  description = "Period for liveness probe checks in seconds"
  type        = number
  default     = 10
}

variable "liveness_probe_failure_threshold" {
  description = "Failure threshold for liveness probe"
  type        = number
  default     = 3
}

variable "liveness_probe_timeout" {
  description = "Timeout for liveness probe in seconds"
  type        = number
  default     = 5
}

# Environment variables
variable "env_vars" {
  description = "List of plain environment variables"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "secret_env_vars" {
  description = "List of secret environment variables"
  type = list(object({
    name      = string
    secret_id = string
    version   = string
  }))
  default = []
}

# Ingress settings
variable "ingress_setting" {
  description = "Ingress setting (INGRESS_TRAFFIC_ALL, INGRESS_TRAFFIC_INTERNAL_ONLY, INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER)"
  type        = string
  default     = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"
}

# Authentication
variable "allow_unauthenticated" {
  description = "Allow unauthenticated access"
  type        = bool
  default     = true
}

variable "invoker_member" {
  description = "IAM member to grant invoker role (if not allowing unauthenticated)"
  type        = string
  default     = ""
}

# Labels and annotations
variable "labels" {
  description = "Labels to apply to the service"
  type        = map(string)
  default     = {}
}

variable "template_annotations" {
  description = "Additional annotations for the template"
  type        = map(string)
  default     = {}
}
