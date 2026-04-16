# ==============================================================================
# STAGING ENVIRONMENT MAIN CONFIGURATION
# Mirrors production but with cost optimizations
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  backend "gcs" {
    bucket = "sync-service-terraform-state"
    prefix = "staging"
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
  connector_min_instances = 2
  connector_max_instances = 3
}

# Secrets
module "secrets" {
  source = "../../modules/secrets"

  project_id     = var.project_id
  project_prefix = var.project_prefix
  labels         = var.labels

  create_jwt_secret      = true
  create_api_keys_secret = true

  secret_accessors = [
    "serviceAccount:${module.cloud_run.service_account_email}"
  ]

  depends_on = [module.cloud_run]
}

# Cloud Run - scale-to-zero but prod-like config
module "cloud_run" {
  source = "../../modules/cloud-run"

  project_id       = var.project_id
  region           = var.region
  service_name     = var.service_name
  container_image  = var.container_image
  vpc_connector_id = module.networking.connector_id

  # Staging: scale-to-zero for cost
  min_instances = 0
  max_instances = 5

  cpu_limit    = "1"
  memory_limit = "1Gi"

  env_vars = [
    { name = "SPRING_PROFILES_ACTIVE", value = "staging" },
    { name = "JAVA_TOOL_OPTIONS", value = "-XX:+UseG1GC -XX:MaxRAMPercentage=75" }
  ]

  secret_env_vars = [
    { name = "SPRING_DATA_MONGODB_URI", secret_id = "${var.project_prefix}-mongodb-uri", version = "latest" },
    { name = "JWT_SECRET", secret_id = "${var.project_prefix}-jwt-secret", version = "latest" }
  ]

  ingress_setting       = "INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER"
  allow_unauthenticated = true

  labels = var.labels

  depends_on = [module.networking]
}

# Load Balancer
module "load_balancer" {
  source = "../../modules/load-balancer"

  project_id             = var.project_id
  region                 = var.region
  service_name           = var.service_name
  cloud_run_service_name = module.cloud_run.service_name
  lb_ip_address          = module.networking.lb_ip_address

  enable_ssl           = true
  ssl_domains          = var.ssl_domains
  enable_http_redirect = true

  # Cloud Armor in log-only mode for staging
  enable_cloud_armor = true
  cloud_armor_action = "log"

  depends_on = [module.cloud_run]
}

# Monitoring
module "monitoring" {
  source = "../../modules/monitoring"

  project_id             = var.project_id
  service_name           = var.service_name
  cloud_run_service_name = module.cloud_run.service_name
  service_domain         = var.service_domain

  alert_email_addresses = var.alert_email_addresses

  # Moderate thresholds for staging
  error_rate_threshold     = 5
  latency_threshold_ms     = 2000
  instance_count_threshold = 5

  depends_on = [module.cloud_run]
}
