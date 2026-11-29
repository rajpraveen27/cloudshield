# =============================================================================
# Security Module — Outputs
# modules/security/outputs.tf
# =============================================================================

output "control_node_sg_id" {
  description = "Security group ID for the control-node"
  value       = aws_security_group.control_node.id
}

output "web_server_sg_id" {
  description = "Security group ID for the web-server"
  value       = aws_security_group.web_server.id
}

output "monitoring_sg_id" {
  description = "Security group ID for the monitoring-server"
  value       = aws_security_group.monitoring.id
}

output "ec2_instance_profile_name" {
  description = "Name of the IAM instance profile for EC2 instances"
  value       = aws_iam_instance_profile.ec2_profile.name
}

output "ec2_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2_role.arn
}

output "github_actions_role_arn" {
  description = "ARN of the GitHub Actions IAM role (use in GitHub Secrets)"
  value       = aws_iam_role.github_actions_role.arn
}

output "github_oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider"
  value       = aws_iam_openid_connect_provider.github_actions.arn
}
