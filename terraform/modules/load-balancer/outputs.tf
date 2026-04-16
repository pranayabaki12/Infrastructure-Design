# ------------------------------------------------------------------------------
# LOAD BALANCER MODULE - OUTPUTS
# ------------------------------------------------------------------------------

output "external_ip" {
  description = "External IP address of the load balancer"
  value       = var.lb_ip_address
}

output "backend_service_id" {
  description = "Backend service ID"
  value       = google_compute_backend_service.backend.id
}

output "url_map_id" {
  description = "URL map ID"
  value       = google_compute_url_map.url_map.id
}

output "https_proxy_id" {
  description = "HTTPS proxy ID"
  value       = var.enable_ssl ? google_compute_target_https_proxy.https_proxy[0].id : null
}

output "security_policy_id" {
  description = "Cloud Armor security policy ID"
  value       = var.enable_cloud_armor ? google_compute_security_policy.policy[0].id : null
}

output "ssl_certificate_id" {
  description = "Managed SSL certificate ID"
  value       = var.enable_ssl ? google_compute_managed_ssl_certificate.cert[0].id : null
}

output "ssl_certificate_status" {
  description = "SSL certificate provisioning status"
  value       = var.enable_ssl ? google_compute_managed_ssl_certificate.cert[0].managed[0].status : null
}
