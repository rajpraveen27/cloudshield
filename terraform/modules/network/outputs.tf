# =============================================================================
# Network Module — Outputs
# modules/network/outputs.tf
# These values are referenced by the security and compute modules
# =============================================================================

output "vpc_id" {
  description = "ID of the CloudShield VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID of the public subnet (where EC2 instances are launched)"
  value       = aws_subnet.public.id
}

output "private_subnet_id" {
  description = "ID of the private subnet (reserved)"
  value       = aws_subnet.private.id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}
