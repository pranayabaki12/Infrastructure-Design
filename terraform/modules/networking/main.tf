# ------------------------------------------------------------------------------
# NETWORKING MODULE
# Creates VPC, subnets, and serverless VPC connector for Cloud Run
# ------------------------------------------------------------------------------

# VPC Network
resource "google_compute_network" "vpc" {
  name                    = "${var.project_prefix}-vpc"
  auto_create_subnetworks = false
  project                 = var.project_id
}

# Primary Subnet for VPC Connector
resource "google_compute_subnetwork" "connector_subnet" {
  name          = "${var.project_prefix}-connector-subnet"
  ip_cidr_range = var.connector_subnet_cidr
  region        = var.region
  network       = google_compute_network.vpc.id
  project       = var.project_id

  private_ip_google_access = true
}

# Serverless VPC Access Connector
resource "google_vpc_access_connector" "connector" {
  name          = "${var.project_prefix}-connector"
  region        = var.region
  project       = var.project_id
  
  subnet {
    name = google_compute_subnetwork.connector_subnet.name
  }

  min_instances = var.connector_min_instances
  max_instances = var.connector_max_instances

  machine_type = var.connector_machine_type
}

# Cloud Router (for NAT if needed)
resource "google_compute_router" "router" {
  name    = "${var.project_prefix}-router"
  region  = var.region
  network = google_compute_network.vpc.id
  project = var.project_id
}

# Cloud NAT (for outbound internet from VPC connector)
resource "google_compute_router_nat" "nat" {
  name                               = "${var.project_prefix}-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  project                            = var.project_id
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# Reserve static IP for Load Balancer
resource "google_compute_global_address" "lb_ip" {
  name    = "${var.project_prefix}-lb-ip"
  project = var.project_id
}
