# =============================================================================
# CloudShield — Terraform Outputs
# outputs.tf
#
# These output values are displayed after 'terraform apply' and can be used:
#   - To build the Ansible inventory (EC2 IP addresses)
#   - To configure monitoring (server IPs)
#   - To identify S3 bucket for report uploads
#   - To reference in scripts and documentation
# =============================================================================

# -----------------------------------------------------------------------------
# EC2 Instance Public IP Addresses
# (Used to build ansible/inventory/hosts.yml after terraform apply)
# -----------------------------------------------------------------------------
output "control_node_public_ip" {
  description = "Public IP of the control-node (runs Ansible, Puppet, Trivy, OpenSCAP)"
  value       = module.compute.control_node_public_ip
}

output "web_server_public_ip" {
  description = "Public IP of the web-server (runs Nginx, monitored by Nagios)"
  value       = module.compute.web_server_public_ip
}

output "monitoring_server_public_ip" {
  description = "Public IP of the monitoring-server (runs Nagios Core)"
  value       = module.compute.monitoring_server_public_ip
}

# -----------------------------------------------------------------------------
# Private IPs (for internal communication within VPC)
# NRPE checks use private IPs to avoid going through the internet gateway
# -----------------------------------------------------------------------------
output "control_node_private_ip" {
  description = "Private IP of control-node (for internal communication)"
  value       = module.compute.control_node_private_ip
}

output "web_server_private_ip" {
  description = "Private IP of web-server (NRPE communication with Nagios)"
  value       = module.compute.web_server_private_ip
}

output "monitoring_server_private_ip" {
  description = "Private IP of monitoring-server"
  value       = module.compute.monitoring_server_private_ip
}

# -----------------------------------------------------------------------------
# S3 Bucket Information
# -----------------------------------------------------------------------------
output "reports_bucket_name" {
  description = "S3 bucket name for compliance reports (used by Python upload script)"
  value       = module.storage.reports_bucket_name
}

output "reports_bucket_arn" {
  description = "ARN of the compliance reports S3 bucket"
  value       = module.storage.reports_bucket_arn
}

# -----------------------------------------------------------------------------
# IAM / Security
# -----------------------------------------------------------------------------
output "ec2_instance_profile_name" {
  description = "IAM instance profile name attached to EC2 instances"
  value       = module.security.ec2_instance_profile_name
}

output "github_actions_role_arn" {
  description = "ARN of the IAM role for GitHub Actions OIDC authentication"
  value       = module.security.github_actions_role_arn
}

# -----------------------------------------------------------------------------
# Network
# -----------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the CloudShield VPC"
  value       = module.network.vpc_id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = module.network.public_subnet_id
}

# -----------------------------------------------------------------------------
# SSH Connection Commands (convenience outputs for first-time setup)
# -----------------------------------------------------------------------------
output "ssh_control_node" {
  description = "SSH command to connect to control-node"
  value       = "ssh -i ~/.ssh/cloudshield-key.pem ubuntu@${module.compute.control_node_public_ip}"
}

output "ssh_web_server" {
  description = "SSH command to connect to web-server"
  value       = "ssh -i ~/.ssh/cloudshield-key.pem ubuntu@${module.compute.web_server_public_ip}"
}

output "ssh_monitoring_server" {
  description = "SSH command to connect to monitoring-server"
  value       = "ssh -i ~/.ssh/cloudshield-key.pem ubuntu@${module.compute.monitoring_server_public_ip}"
}

output "nagios_web_ui_url" {
  description = "URL to access Nagios web interface"
  value       = "http://${module.compute.monitoring_server_public_ip}/nagios"
}

output "web_server_url" {
  description = "URL to access the web server"
  value       = "http://${module.compute.web_server_public_ip}"
}
