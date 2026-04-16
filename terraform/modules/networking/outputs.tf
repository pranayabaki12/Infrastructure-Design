# ------------------------------------------------------------------------------
# NETWORKING MODULE - OUTPUTS
# ------------------------------------------------------------------------------

output "vpc_id" {
  description = "VPC network ID"
  value       = google_compute_network.vpc.id
}

output "vpc_name" {
  description = "VPC network name"
  value       = google_compute_network.vpc.name
}

output "vpc_self_link" {
  description = "VPC network self link"
  value       = google_compute_network.vpc.self_link
}

output "connector_id" {
  description = "Serverless VPC connector ID"
  value       = google_vpc_access_connector.connector.id
}

output "connector_name" {
  description = "Serverless VPC connector name"
  value       = google_vpc_access_connector.connector.name
}

output "lb_ip_address" {
  description = "Static IP address for load balancer"
  value       = google_compute_global_address.lb_ip.address
}

output "lb_ip_name" {
  description = "Static IP name for load balancer"
  value       = google_compute_global_address.lb_ip.name
}

output "connector_subnet_cidr" {
  description = "VPC connector subnet CIDR"
  value       = google_compute_subnetwork.connector_subnet.ip_cidr_range
}
