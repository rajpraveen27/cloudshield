# =============================================================================
# Storage Module — Variables
# modules/storage/variables.tf
# =============================================================================

variable "reports_bucket_name" {
  description = "Name of the S3 bucket for compliance reports"
  type        = string
}

variable "state_bucket_name" {
  description = "Name of the S3 bucket for Terraform state"
  type        = string
}

variable "dynamodb_lock_table" {
  description = "Name of the DynamoDB table for Terraform state locking"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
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
