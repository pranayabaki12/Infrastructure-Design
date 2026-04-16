# ------------------------------------------------------------------------------
# MONITORING MODULE - LOG-BASED METRICS
# ------------------------------------------------------------------------------

# Log-based metric for application errors
resource "google_logging_metric" "app_errors" {
  name    = "${var.service_name}-errors"
  project = var.project_id
  filter  = "resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"${var.cloud_run_service_name}\" AND severity>=ERROR"

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "severity"
      value_type  = "STRING"
      description = "Log severity level"
    }
  }

  label_extractors = {
    "severity" = "EXTRACT(severity)"
  }
}

# Log-based metric for slow requests
resource "google_logging_metric" "slow_requests" {
  name    = "${var.service_name}-slow-requests"
  project = var.project_id
  filter  = "resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"${var.cloud_run_service_name}\" AND jsonPayload.latency_ms > ${var.slow_request_threshold_ms}"

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
  }
}

# Log-based metric for authentication failures
resource "google_logging_metric" "auth_failures" {
  count = var.enable_auth_metrics ? 1 : 0

  name    = "${var.service_name}-auth-failures"
  project = var.project_id
  filter  = "resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"${var.cloud_run_service_name}\" AND (jsonPayload.event=\"auth_failed\" OR jsonPayload.message=~\"authentication failed\")"

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
  }
}

# Log-based metric for MongoDB connection errors
resource "google_logging_metric" "mongodb_errors" {
  name    = "${var.service_name}-mongodb-errors"
  project = var.project_id
  filter  = "resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"${var.cloud_run_service_name}\" AND (textPayload=~\"MongoException\" OR jsonPayload.message=~\"MongoDB|mongo\")"

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
  }
}

# Alert for MongoDB connection errors
resource "google_monitoring_alert_policy" "mongodb_errors" {
  display_name = "${var.service_name} - MongoDB Connection Errors"
  combiner     = "OR"
  project      = var.project_id

  conditions {
    display_name = "MongoDB Errors > 0"
    condition_threshold {
      filter          = "metric.type=\"logging.googleapis.com/user/${google_logging_metric.mongodb_errors.name}\" AND resource.type=\"cloud_run_revision\""
      duration        = "60s"
      comparison      = "COMPARISON_GT"
      threshold_value = 0

      trigger {
        count = 1
      }

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "604800s"
  }

  documentation {
    content   = "MongoDB connection errors detected for ${var.service_name}. Check database connectivity and credentials."
    mime_type = "text/markdown"
  }
}
