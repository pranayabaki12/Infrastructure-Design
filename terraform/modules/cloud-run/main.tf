# ------------------------------------------------------------------------------
# CLOUD RUN MODULE
# Deploys the sync-service to Cloud Run with proper configuration
# ------------------------------------------------------------------------------

# Service Account for Cloud Run
resource "google_service_account" "cloud_run_sa" {
  account_id   = "${var.service_name}-sa"
  display_name = "${var.service_name} Runtime Service Account"
  project      = var.project_id
}

# Cloud Run Service
resource "google_cloud_run_v2_service" "service" {
  name     = var.service_name
  location = var.region
  project  = var.project_id

  template {
    service_account = google_service_account.cloud_run_sa.email

    scaling {
      min_instance_count = var.min_instances
      max_instance_count = var.max_instances
    }

    vpc_access {
      connector = var.vpc_connector_id
      egress    = "PRIVATE_RANGES_ONLY"
    }

    timeout = "${var.request_timeout}s"

    containers {
      image = var.container_image

      ports {
        container_port = var.container_port
      }

      resources {
        limits = {
          cpu    = var.cpu_limit
          memory = var.memory_limit
        }
        cpu_idle          = var.cpu_idle
        startup_cpu_boost = var.startup_cpu_boost
      }

      # Environment variables from secrets
      dynamic "env" {
        for_each = var.secret_env_vars
        content {
          name = env.value.name
          value_source {
            secret_key_ref {
              secret  = env.value.secret_id
              version = env.value.version
            }
          }
        }
      }

      # Plain environment variables
      dynamic "env" {
        for_each = var.env_vars
        content {
          name  = env.value.name
          value = env.value.value
        }
      }

      # Startup probe
      startup_probe {
        http_get {
          path = var.health_check_path
          port = var.container_port
        }
        initial_delay_seconds = var.startup_probe_initial_delay
        period_seconds        = var.startup_probe_period
        failure_threshold     = var.startup_probe_failure_threshold
        timeout_seconds       = var.startup_probe_timeout
      }

      # Liveness probe
      liveness_probe {
        http_get {
          path = var.health_check_path
          port = var.container_port
        }
        period_seconds    = var.liveness_probe_period
        failure_threshold = var.liveness_probe_failure_threshold
        timeout_seconds   = var.liveness_probe_timeout
      }
    }

    # Annotations
    annotations = merge(
      {
        "autoscaling.knative.dev/minScale" = tostring(var.min_instances)
        "autoscaling.knative.dev/maxScale" = tostring(var.max_instances)
      },
      var.template_annotations
    )
  }

  # Traffic configuration
  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }

  # Ingress settings - only allow from load balancer
  ingress = var.ingress_setting

  labels = var.labels

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image, # Managed by CI/CD
    ]
  }
}

# IAM binding for invokers (if using IAM authentication)
resource "google_cloud_run_v2_service_iam_member" "invoker" {
  count = var.allow_unauthenticated ? 0 : 1

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.service.name
  role     = "roles/run.invoker"
  member   = var.invoker_member
}

# Allow unauthenticated access (for public APIs behind Load Balancer)
resource "google_cloud_run_v2_service_iam_member" "all_users" {
  count = var.allow_unauthenticated ? 1 : 0

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.service.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
