# ------------------------------------------------------------------------------
# NETWORKING MODULE - FIREWALL RULES
# ------------------------------------------------------------------------------

# Allow health check traffic from Google Load Balancer
resource "google_compute_firewall" "allow_health_check" {
  name    = "${var.project_prefix}-allow-health-check"
  network = google_compute_network.vpc.name
  project = var.project_id

  allow {
    protocol = "tcp"
    ports    = ["443", "8080"]
  }

  # Google health check IP ranges
  source_ranges = [
    "130.211.0.0/22",
    "35.191.0.0/16"
  ]

  target_tags = ["allow-health-check"]

  description = "Allow health check traffic from Google Load Balancer"
}

# Allow internal traffic within VPC
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.project_prefix}-allow-internal"
  network = google_compute_network.vpc.name
  project = var.project_id

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]

  description = "Allow internal traffic within VPC"
}

# Deny all ingress (except explicitly allowed)
resource "google_compute_firewall" "deny_all_ingress" {
  name     = "${var.project_prefix}-deny-all-ingress"
  network  = google_compute_network.vpc.name
  project  = var.project_id
  priority = 65534

  deny {
    protocol = "all"
  }

  source_ranges = ["0.0.0.0/0"]

  description = "Deny all ingress traffic by default"
}

# Allow egress to MongoDB Atlas (if using specific IP ranges)
# Note: For VPC peering, use the peered network CIDR instead
resource "google_compute_firewall" "allow_mongodb_egress" {
  name      = "${var.project_prefix}-allow-mongodb-egress"
  network   = google_compute_network.vpc.name
  project   = var.project_id
  direction = "EGRESS"

  allow {
    protocol = "tcp"
    ports    = ["27017"]
  }

  # This will be the Atlas VPC CIDR after peering
  # Update with actual Atlas VPC CIDR
  destination_ranges = var.mongodb_atlas_cidr != "" ? [var.mongodb_atlas_cidr] : ["10.0.0.0/8"]

  description = "Allow egress to MongoDB Atlas"
}

variable "mongodb_atlas_cidr" {
  description = "MongoDB Atlas VPC CIDR (after peering)"
  type        = string
  default     = ""
}
