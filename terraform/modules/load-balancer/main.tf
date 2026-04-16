# ------------------------------------------------------------------------------
# LOAD BALANCER MODULE
# Creates Global HTTP(S) Load Balancer for Cloud Run
# ------------------------------------------------------------------------------

# Serverless NEG for Cloud Run
resource "google_compute_region_network_endpoint_group" "serverless_neg" {
  name                  = "${var.service_name}-neg"
  network_endpoint_type = "SERVERLESS"
  region                = var.region
  project               = var.project_id

  cloud_run {
    service = var.cloud_run_service_name
  }
}

# Backend Service
resource "google_compute_backend_service" "backend" {
  name        = "${var.service_name}-backend"
  project     = var.project_id
  protocol    = "HTTP"
  port_name   = "http"
  timeout_sec = var.backend_timeout

  backend {
    group = google_compute_region_network_endpoint_group.serverless_neg.id
  }

  # Cloud Armor security policy
  security_policy = var.enable_cloud_armor ? google_compute_security_policy.policy[0].id : null

  # Logging
  log_config {
    enable      = var.enable_logging
    sample_rate = var.log_sample_rate
  }

  # Health check (not required for serverless NEG but good practice)
  health_checks = []

  # Connection draining timeout
  connection_draining_timeout_sec = var.connection_draining_timeout
}

# URL Map
resource "google_compute_url_map" "url_map" {
  name            = "${var.service_name}-url-map"
  project         = var.project_id
  default_service = google_compute_backend_service.backend.id

  # Optional: Path-based routing
  dynamic "host_rule" {
    for_each = var.host_rules
    content {
      hosts        = host_rule.value.hosts
      path_matcher = host_rule.value.path_matcher
    }
  }

  dynamic "path_matcher" {
    for_each = var.path_matchers
    content {
      name            = path_matcher.value.name
      default_service = google_compute_backend_service.backend.id

      dynamic "path_rule" {
        for_each = path_matcher.value.path_rules
        content {
          paths   = path_rule.value.paths
          service = google_compute_backend_service.backend.id
        }
      }
    }
  }
}

# Managed SSL Certificate
resource "google_compute_managed_ssl_certificate" "cert" {
  count = var.enable_ssl ? 1 : 0

  name    = "${var.service_name}-cert"
  project = var.project_id

  managed {
    domains = var.ssl_domains
  }
}

# HTTPS Target Proxy
resource "google_compute_target_https_proxy" "https_proxy" {
  count = var.enable_ssl ? 1 : 0

  name             = "${var.service_name}-https-proxy"
  project          = var.project_id
  url_map          = google_compute_url_map.url_map.id
  ssl_certificates = [google_compute_managed_ssl_certificate.cert[0].id]
}

# HTTP Target Proxy (for redirect)
resource "google_compute_target_http_proxy" "http_proxy" {
  count = var.enable_http_redirect ? 1 : 0

  name    = "${var.service_name}-http-proxy"
  project = var.project_id
  url_map = google_compute_url_map.redirect_url_map[0].id
}

# HTTP to HTTPS Redirect URL Map
resource "google_compute_url_map" "redirect_url_map" {
  count = var.enable_http_redirect ? 1 : 0

  name    = "${var.service_name}-redirect"
  project = var.project_id

  default_url_redirect {
    https_redirect         = true
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
    strip_query            = false
  }
}

# Global Forwarding Rule (HTTPS)
resource "google_compute_global_forwarding_rule" "https" {
  count = var.enable_ssl ? 1 : 0

  name       = "${var.service_name}-https-rule"
  project    = var.project_id
  target     = google_compute_target_https_proxy.https_proxy[0].id
  port_range = "443"
  ip_address = var.lb_ip_address

  load_balancing_scheme = "EXTERNAL_MANAGED"
}

# Global Forwarding Rule (HTTP - for redirect)
resource "google_compute_global_forwarding_rule" "http" {
  count = var.enable_http_redirect ? 1 : 0

  name       = "${var.service_name}-http-rule"
  project    = var.project_id
  target     = google_compute_target_http_proxy.http_proxy[0].id
  port_range = "80"
  ip_address = var.lb_ip_address

  load_balancing_scheme = "EXTERNAL_MANAGED"
}
