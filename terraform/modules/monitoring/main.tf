# ------------------------------------------------------------------------------
# MONITORING MODULE
# Sets up dashboards, alerting, and uptime checks
# ------------------------------------------------------------------------------

# Notification Channel - Email
resource "google_monitoring_notification_channel" "email" {
  count = length(var.alert_email_addresses) > 0 ? 1 : 0

  display_name = "${var.service_name} Email Alerts"
  type         = "email"
  project      = var.project_id

  labels = {
    email_address = var.alert_email_addresses[0]
  }
}

# Notification Channel - Slack (optional)
resource "google_monitoring_notification_channel" "slack" {
  count = var.slack_webhook_url != "" ? 1 : 0

  display_name = "${var.service_name} Slack Alerts"
  type         = "slack"
  project      = var.project_id

  labels = {
    channel_name = var.slack_channel_name
  }

  sensitive_labels {
    auth_token = var.slack_webhook_url
  }
}

# Uptime Check - Health Endpoint
resource "google_monitoring_uptime_check_config" "health_check" {
  display_name = "${var.service_name}-health-check"
  timeout      = "10s"
  period       = "60s"
  project      = var.project_id

  http_check {
    path         = var.health_check_path
    port         = 443
    use_ssl      = true
    validate_ssl = true
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = var.service_domain
    }
  }

  content_matchers {
    content = "UP"
    matcher = "CONTAINS_STRING"
  }
}

# Uptime Check - API Ping
resource "google_monitoring_uptime_check_config" "api_ping" {
  count = var.api_ping_path != "" ? 1 : 0

  display_name = "${var.service_name}-api-ping"
  timeout      = "10s"
  period       = "60s"
  project      = var.project_id

  http_check {
    path         = var.api_ping_path
    port         = 443
    use_ssl      = true
    validate_ssl = true
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = var.service_domain
    }
  }
}

# Alert Policy - Uptime Check Failure
resource "google_monitoring_alert_policy" "uptime_alert" {
  display_name = "${var.service_name} - Uptime Check Failed"
  combiner     = "OR"
  project      = var.project_id

  conditions {
    display_name = "Uptime Check Failure"
    condition_threshold {
      filter          = "resource.type = \"uptime_url\" AND metric.type = \"monitoring.googleapis.com/uptime_check/check_passed\" AND metric.labels.check_id = \"${google_monitoring_uptime_check_config.health_check.uptime_check_id}\""
      duration        = "120s"
      comparison      = "COMPARISON_LT"
      threshold_value = 1

      trigger {
        count = 2
      }

      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_FRACTION_TRUE"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "604800s"
  }

  documentation {
    content   = "The uptime check for ${var.service_name} has failed. Please investigate immediately."
    mime_type = "text/markdown"
  }
}

# Alert Policy - High Error Rate
resource "google_monitoring_alert_policy" "error_rate" {
  display_name = "${var.service_name} - High Error Rate"
  combiner     = "OR"
  project      = var.project_id

  conditions {
    display_name = "Error Rate > ${var.error_rate_threshold}%"
    condition_threshold {
      filter          = "resource.type = \"cloud_run_revision\" AND resource.labels.service_name = \"${var.cloud_run_service_name}\" AND metric.type = \"run.googleapis.com/request_count\" AND metric.labels.response_code_class >= \"5xx\""
      duration        = "300s"
      comparison      = "COMPARISON_GT"
      threshold_value = var.error_rate_threshold

      trigger {
        count = 1
      }

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "604800s"
  }

  documentation {
    content   = "The error rate for ${var.service_name} has exceeded ${var.error_rate_threshold}%. Please investigate the logs."
    mime_type = "text/markdown"
  }
}

# Alert Policy - High Latency
resource "google_monitoring_alert_policy" "high_latency" {
  display_name = "${var.service_name} - High Latency"
  combiner     = "OR"
  project      = var.project_id

  conditions {
    display_name = "P95 Latency > ${var.latency_threshold_ms}ms"
    condition_threshold {
      filter          = "resource.type = \"cloud_run_revision\" AND resource.labels.service_name = \"${var.cloud_run_service_name}\" AND metric.type = \"run.googleapis.com/request_latencies\""
      duration        = "600s"
      comparison      = "COMPARISON_GT"
      threshold_value = var.latency_threshold_ms

      trigger {
        count = 1
      }

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_PERCENTILE_95"
        cross_series_reducer = "REDUCE_MEAN"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "604800s"
  }

  documentation {
    content   = "The P95 latency for ${var.service_name} has exceeded ${var.latency_threshold_ms}ms. Consider scaling or optimizing."
    mime_type = "text/markdown"
  }
}

# Alert Policy - High Instance Count
resource "google_monitoring_alert_policy" "high_instance_count" {
  display_name = "${var.service_name} - High Instance Count"
  combiner     = "OR"
  project      = var.project_id

  conditions {
    display_name = "Instance Count > ${var.instance_count_threshold}"
    condition_threshold {
      filter          = "resource.type = \"cloud_run_revision\" AND resource.labels.service_name = \"${var.cloud_run_service_name}\" AND metric.type = \"run.googleapis.com/container/instance_count\""
      duration        = "900s"
      comparison      = "COMPARISON_GT"
      threshold_value = var.instance_count_threshold

      trigger {
        count = 1
      }

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_SUM"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "604800s"
  }

  documentation {
    content   = "The instance count for ${var.service_name} has exceeded ${var.instance_count_threshold}. Monitor costs and traffic patterns."
    mime_type = "text/markdown"
  }
}

# Locals
locals {
  notification_channels = compact([
    length(var.alert_email_addresses) > 0 ? google_monitoring_notification_channel.email[0].id : "",
    var.slack_webhook_url != "" ? google_monitoring_notification_channel.slack[0].id : ""
  ])
}
