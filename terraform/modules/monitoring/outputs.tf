# ------------------------------------------------------------------------------
# MONITORING MODULE - OUTPUTS
# ------------------------------------------------------------------------------

output "uptime_check_id" {
  description = "Uptime check ID"
  value       = google_monitoring_uptime_check_config.health_check.uptime_check_id
}

output "email_notification_channel_id" {
  description = "Email notification channel ID"
  value       = length(var.alert_email_addresses) > 0 ? google_monitoring_notification_channel.email[0].id : null
}

output "slack_notification_channel_id" {
  description = "Slack notification channel ID"
  value       = var.slack_webhook_url != "" ? google_monitoring_notification_channel.slack[0].id : null
}

output "error_rate_alert_policy_id" {
  description = "Error rate alert policy ID"
  value       = google_monitoring_alert_policy.error_rate.id
}

output "latency_alert_policy_id" {
  description = "High latency alert policy ID"
  value       = google_monitoring_alert_policy.high_latency.id
}

output "uptime_alert_policy_id" {
  description = "Uptime check alert policy ID"
  value       = google_monitoring_alert_policy.uptime_alert.id
}

output "log_metric_errors_name" {
  description = "Application errors log-based metric name"
  value       = google_logging_metric.app_errors.name
}

output "log_metric_slow_requests_name" {
  description = "Slow requests log-based metric name"
  value       = google_logging_metric.slow_requests.name
}
