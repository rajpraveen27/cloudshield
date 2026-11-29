# =============================================================================
# CloudShield — Terraform Providers and Backend Configuration
# providers.tf
#
# This file configures:
#   1. The required Terraform version and AWS provider version
#   2. The S3 remote backend for storing Terraform state
#   3. The AWS provider with region and default tags
#
# IMPORTANT: The backend bucket and DynamoDB table must exist BEFORE
# running 'terraform init'. Use scripts/bootstrap-state.sh to create them.
# =============================================================================

terraform {
  # Minimum Terraform version required for all features used
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"  # Allow any 5.x version for stability
    }
  }

  # Remote state backend — stores terraform.tfstate in S3 with DynamoDB locking
  # This prevents concurrent applies from corrupting state
  backend "s3" {
    bucket         = "cloudshield-tfstate-506318771000"  # Update with your account ID
    key            = "cloudshield/terraform.tfstate"      # Path within the bucket
    region         = "ap-south-1"
    encrypt        = true                                  # Encrypt state at rest
    dynamodb_table = "cloudshield-tf-lock"                # For state locking
    profile        = "cloudshield"                         # AWS CLI profile to use
  }
}

# =============================================================================
# AWS Provider Configuration
# =============================================================================
provider "aws" {
  region  = var.aws_region
  profile = "cloudshield"  # Uses ~/.aws/credentials [cloudshield] profile

  # Default tags applied to ALL resources created by this Terraform config.
  # This makes cost tracking and resource identification much easier.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      Owner       = var.owner
      ManagedBy   = "Terraform"
      Repository  = "cloudshield"
    }
  }
}
