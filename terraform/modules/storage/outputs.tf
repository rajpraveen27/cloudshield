# =============================================================================
# Storage Module — Outputs
# modules/storage/outputs.tf
# =============================================================================

output "reports_bucket_name" {
  description = "Name of the compliance reports S3 bucket"
  value       = aws_s3_bucket.reports.id
}

output "reports_bucket_arn" {
  description = "ARN of the compliance reports S3 bucket"
  value       = aws_s3_bucket.reports.arn
}

output "dynamodb_lock_table_name" {
  description = "Name of the DynamoDB state lock table"
  value       = aws_dynamodb_table.tf_lock.name
}

output "dynamodb_lock_table_arn" {
  description = "ARN of the DynamoDB state lock table"
  value       = aws_dynamodb_table.tf_lock.arn
}
