# =============================================================================
# Security Module — Variables
# modules/security/variables.tf
# =============================================================================

variable "vpc_id" {
  description = "ID of the VPC where security groups are created"
  type        = string
}

variable "reports_bucket_arn" {
  description = "ARN of the S3 reports bucket (used in IAM policy)"
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed for SSH access"
  type        = string
}

variable "allowed_nagios_cidr" {
  description = "CIDR block allowed for Nagios web UI access"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository (username/repo) for OIDC trust policy"
  type        = string
}

variable "github_actions_role_name" {
  description = "Name for the GitHub Actions IAM role"
  type        = string
}

variable "aws_account_id" {
  description = "AWS account ID"
  type        = string
}

variable "project_name" {
  description = "Project name for tagging"
  type        = string
}

variable "environment" {
  description = "Environment for tagging"
  type        = string
}
