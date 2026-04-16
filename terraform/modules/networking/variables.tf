# ------------------------------------------------------------------------------
# NETWORKING MODULE - VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "project_prefix" {
  description = "Prefix for resource naming"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
}

variable "connector_subnet_cidr" {
  description = "CIDR range for serverless VPC connector subnet"
  type        = string
  default     = "10.0.2.0/28"
}

variable "connector_min_instances" {
  description = "Minimum instances for VPC connector"
  type        = number
  default     = 2
}

variable "connector_max_instances" {
  description = "Maximum instances for VPC connector"
  type        = number
  default     = 3
}

variable "connector_machine_type" {
  description = "Machine type for VPC connector"
  type        = string
  default     = "e2-micro"
}
