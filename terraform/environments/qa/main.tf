# ------------------------------------------------------------------------------
# QA ENVIRONMENT MAIN CONFIGURATION
# Cost-optimized for non-production workloads
# ------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  backend "gcs" {
    bucket = "sync-service-terraform-state"
    prefix = "qa"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# Networking
module "networking" {
  source = "../../modules/networking"

  project_id              = var.project_id
  project_prefix          = var.project_prefix
  region                  = var.region
  connector_subnet_cidr   = "10.0.2.0/28"
  connector_min_instances = 2
  connector_max_instances = 3
  connector_machine_type  = "e2-micro"
}

# Secrets
module "secrets" {
  source = "../../modules/secrets"

  project_id     = var.project_id
  project_prefix = var.project_prefix
  labels         = var.labels

  create_jwt_secret            = true
  create_api_keys_secret       = false
  create_encryption_key_secret = false
  create_initial_versions      = true

  secret_accessors = [
    "serviceAccount:${module.cloud_run.service_account_email}"
  ]

  depends_on = [module.cloud_run]
}

# Cloud Run - scale-to-zero enabled for cost savings
module "cloud_run" {
  source = "../../modules/cloud-run"

  project_id       = var.project_id
  region           = var.region
  service_name     = var.service_name
  container_image  = var.container_image
  vpc_connector_id = module.networking.connector_id

  # QA scaling - scale-to-zero for cost savings
  min_instances = 0
  max_instances = 2

  # Resources - smaller for QA
  cpu_limit         = "1"
  memory_limit      = "512Mi"
  cpu_idle          = true
  startup_cpu_boost = true
  request_timeout   = 300

  # Health checks
  health_check_path               = "/actuator/health/liveness"
  startup_probe_initial_delay     = 15
  startup_probe_period            = 5
  startup_probe_failure_threshold = 15

  # Environment variables
  env_vars = [
    { name = "SPRING_PROFILES_ACTIVE", value = "qa" },
    { name = "JAVA_TOOL_OPTIONS", value = "-XX:+UseSerialGC -Xss256k -XX:MaxRAMPercentage=75" }
  ]

  secret_env_vars = [
    { name = "SPRING_DATA_MONGODB_URI", secret_id = "${var.project_prefix}-mongodb-uri", version = "latest" }
  ]

  # QA - allow direct access (no load balancer required)
  ingress_setting       = "INGRESS_TRAFFIC_ALL"
  allow_unauthenticated = true

  labels = var.labels

  depends_on = [module.networking]
}

# Note: Load Balancer and Monitoring are optional for QA
# Uncomment if needed

# module "load_balancer" {
#   source = "../../modules/load-balancer"
#   # ... configuration
# }

# Basic monitoring only
module "monitoring" {
  source = "../../modules/monitoring"

  project_id             = var.project_id
  service_name           = var.service_name
  cloud_run_service_name = module.cloud_run.service_name
  service_domain         = replace(module.cloud_run.service_uri, "https://", "")

  # Notification channels - email only for QA
  alert_email_addresses = var.alert_email_addresses

  # Relaxed thresholds for QA
  error_rate_threshold     = 10
  latency_threshold_ms     = 5000
  instance_count_threshold = 2

  depends_on = [module.cloud_run]
}
