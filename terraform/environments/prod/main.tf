# ------------------------------------------------------------------------------
# PRODUCTION ENVIRONMENT MAIN CONFIGURATION
# ------------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  backend "gcs" {
    bucket = "sync-service-terraform-state"
    prefix = "prod"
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
  connector_max_instances = 5
  connector_machine_type  = "e2-micro"
}

# Secrets
module "secrets" {
  source = "../../modules/secrets"

  project_id     = var.project_id
  project_prefix = var.project_prefix
  labels         = var.labels

  create_jwt_secret            = true
  create_api_keys_secret       = true
  create_encryption_key_secret = false
  create_initial_versions      = false

  secret_accessors = [
    "serviceAccount:${module.cloud_run.service_account_email}"
  ]

  depends_on = [module.cloud_run]
}

# Cloud Run
module "cloud_run" {
  source = "../../modules/cloud-run"

  project_id       = var.project_id
  region           = var.region
  service_name     = var.service_name
  container_image  = var.container_image
  vpc_connector_id = module.networking.connector_id

  # Production scaling - no scale-to-zero
  min_instances = 1
  max_instances = 10

  # Resources
  cpu_limit         = "1"
  memory_limit      = "1Gi"
  cpu_idle          = false
  startup_cpu_boost = true
  request_timeout   = 300

  # Health checks
  health_check_path               = "/actuator/health/liveness"
  startup_probe_initial_delay     = 10
  startup_probe_period            = 5
  startup_probe_failure_threshold = 12

  # Environment variables
  env_vars = [
    { name = "SPRING_PROFILES_ACTIVE", value = "prod" },
    { name = "JAVA_TOOL_OPTIONS", value = "-XX:+UseG1GC -XX:MaxRAMPercentage=75" }
  ]

  secret_env_vars = [
    { name = "SPRING_DATA_MONGODB_URI", secret_id = "${var.project_prefix}-mongodb-uri", version = "latest" },
    { name = "JWT_SECRET", secret_id = "${var.project_prefix}-jwt-secret", version = "latest" }
  ]

  # Ingress - only from load balancer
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

  # SSL
  enable_ssl         = true
  ssl_domains        = var.ssl_domains
  enable_http_redirect = true

  # Cloud Armor - enforce in production
  enable_cloud_armor  = true
  cloud_armor_action  = "deny(403)"
  enable_rate_limiting = true
  rate_limit_count     = 100
  rate_limit_interval  = 60

  # Logging
  enable_logging  = true
  log_sample_rate = 1.0

  depends_on = [module.cloud_run]
}

# Monitoring
module "monitoring" {
  source = "../../modules/monitoring"

  project_id             = var.project_id
  service_name           = var.service_name
  cloud_run_service_name = module.cloud_run.service_name
  service_domain         = var.service_domain

  # Notification channels
  alert_email_addresses = var.alert_email_addresses
  slack_webhook_url     = var.slack_webhook_url
  slack_channel_name    = "#prod-alerts"

  # Alert thresholds - tighter for production
  error_rate_threshold     = 1
  latency_threshold_ms     = 1500
  instance_count_threshold = 8

  depends_on = [module.cloud_run]
}
