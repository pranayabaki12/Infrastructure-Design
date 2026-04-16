# ------------------------------------------------------------------------------
# LOAD BALANCER MODULE - CLOUD ARMOR (WAF)
# ------------------------------------------------------------------------------

# Cloud Armor Security Policy
resource "google_compute_security_policy" "policy" {
  count = var.enable_cloud_armor ? 1 : 0

  name    = "${var.service_name}-security-policy"
  project = var.project_id

  # Default rule - allow all traffic
  rule {
    action   = "allow"
    priority = "2147483647"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    description = "Default rule - allow traffic"
  }

  # Block common SQL injection attacks
  rule {
    action   = var.cloud_armor_action
    priority = "1000"
    match {
      expr {
        expression = "evaluatePreconfiguredExpr('sqli-v33-stable')"
      }
    }
    description = "SQL injection protection"
  }

  # Block common XSS attacks
  rule {
    action   = var.cloud_armor_action
    priority = "1001"
    match {
      expr {
        expression = "evaluatePreconfiguredExpr('xss-v33-stable')"
      }
    }
    description = "XSS protection"
  }

  # Block common LFI attacks
  rule {
    action   = var.cloud_armor_action
    priority = "1002"
    match {
      expr {
        expression = "evaluatePreconfiguredExpr('lfi-v33-stable')"
      }
    }
    description = "Local file inclusion protection"
  }

  # Block common RFI attacks
  rule {
    action   = var.cloud_armor_action
    priority = "1003"
    match {
      expr {
        expression = "evaluatePreconfiguredExpr('rfi-v33-stable')"
      }
    }
    description = "Remote file inclusion protection"
  }

  # Rate limiting rule
  dynamic "rule" {
    for_each = var.enable_rate_limiting ? [1] : []
    content {
      action   = "rate_based_ban"
      priority = "900"
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = ["*"]
        }
      }
      rate_limit_options {
        conform_action = "allow"
        exceed_action  = "deny(429)"
        enforce_on_key = "IP"
        rate_limit_threshold {
          count        = var.rate_limit_count
          interval_sec = var.rate_limit_interval
        }
        ban_duration_sec = var.rate_limit_ban_duration
      }
      description = "Rate limiting rule"
    }
  }

  # Optional: Block specific countries (geo-blocking)
  dynamic "rule" {
    for_each = length(var.blocked_countries) > 0 ? [1] : []
    content {
      action   = "deny(403)"
      priority = "800"
      match {
        expr {
          expression = "origin.region_code in ${jsonencode(var.blocked_countries)}"
        }
      }
      description = "Geo-blocking rule"
    }
  }

  # Optional: Allow only specific IP ranges
  dynamic "rule" {
    for_each = length(var.allowed_ip_ranges) > 0 ? [1] : []
    content {
      action   = "allow"
      priority = "100"
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = var.allowed_ip_ranges
        }
      }
      description = "Allowed IP ranges"
    }
  }

  # Deny all if IP allowlist is enabled
  dynamic "rule" {
    for_each = var.enable_ip_allowlist ? [1] : []
    content {
      action   = "deny(403)"
      priority = "2147483646"
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = ["*"]
        }
      }
      description = "Deny all - IP allowlist mode"
    }
  }
}

# Variables for Cloud Armor
variable "enable_cloud_armor" {
  description = "Enable Cloud Armor security policy"
  type        = bool
  default     = true
}

variable "cloud_armor_action" {
  description = "Action for Cloud Armor rules (deny(403) or log)"
  type        = string
  default     = "deny(403)"
}

variable "enable_rate_limiting" {
  description = "Enable rate limiting"
  type        = bool
  default     = true
}

variable "rate_limit_count" {
  description = "Number of requests allowed per interval"
  type        = number
  default     = 100
}

variable "rate_limit_interval" {
  description = "Rate limit interval in seconds"
  type        = number
  default     = 60
}

variable "rate_limit_ban_duration" {
  description = "Ban duration in seconds when rate limit exceeded"
  type        = number
  default     = 300
}

variable "blocked_countries" {
  description = "List of country codes to block"
  type        = list(string)
  default     = []
}

variable "allowed_ip_ranges" {
  description = "List of allowed IP ranges (CIDR notation)"
  type        = list(string)
  default     = []
}

variable "enable_ip_allowlist" {
  description = "Enable IP allowlist mode (deny all except allowed IPs)"
  type        = bool
  default     = false
}
