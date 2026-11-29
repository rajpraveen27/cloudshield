# =============================================================================
# Compute Module — Outputs
# modules/compute/outputs.tf
# =============================================================================

output "control_node_public_ip" {
  description = "Public IP of the control-node"
  value       = aws_instance.control_node.public_ip
}

output "control_node_private_ip" {
  description = "Private IP of the control-node"
  value       = aws_instance.control_node.private_ip
}

output "control_node_instance_id" {
  description = "Instance ID of the control-node"
  value       = aws_instance.control_node.id
}

output "web_server_public_ip" {
  description = "Public IP of the web-server"
  value       = aws_instance.web_server.public_ip
}

output "web_server_private_ip" {
  description = "Private IP of the web-server"
  value       = aws_instance.web_server.private_ip
}

output "web_server_instance_id" {
  description = "Instance ID of the web-server"
  value       = aws_instance.web_server.id
}

output "monitoring_server_public_ip" {
  description = "Public IP of the monitoring-server"
  value       = aws_instance.monitoring.public_ip
}

output "monitoring_server_private_ip" {
  description = "Private IP of the monitoring-server"
  value       = aws_instance.monitoring.private_ip
}

output "monitoring_server_instance_id" {
  description = "Instance ID of the monitoring-server"
  value       = aws_instance.monitoring.id
}
