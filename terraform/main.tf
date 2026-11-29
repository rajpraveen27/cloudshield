# =============================================================================
# CloudShield — Terraform Root Module
# main.tf
#
# This is the root module that orchestrates all sub-modules:
#   1. network  — VPC, subnets, internet gateway, route tables
#   2. storage  — S3 buckets, DynamoDB table (must be first — EC2 needs IAM)
#   3. security — Security groups, IAM roles, OIDC provider
#   4. compute  — EC2 instances, using outputs from network and security
#
# IMPORTANT: Run 'terraform plan' and review before 'terraform apply'!
# =============================================================================

# -----------------------------------------------------------------------------
# Module: Network
# Creates the VPC, subnets, internet gateway, and route tables
# This must be created first because compute depends on subnet IDs
# -----------------------------------------------------------------------------
module "network" {
  source = "./modules/network"

  # Pass in the CIDR blocks from variables
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  aws_region          = var.aws_region

  # Tags
  project_name = var.project_name
  environment  = var.environment
}

# -----------------------------------------------------------------------------
# Module: Storage
# Creates S3 buckets and DynamoDB table
# S3 must exist before EC2 instances start (they upload reports at boot)
# -----------------------------------------------------------------------------
module "storage" {
  source = "./modules/storage"

  reports_bucket_name = var.reports_bucket_name
  state_bucket_name   = var.state_bucket_name
  dynamodb_lock_table = var.dynamodb_lock_table
  aws_region          = var.aws_region

  # Tags
  project_name = var.project_name
  environment  = var.environment
}

# -----------------------------------------------------------------------------
# Module: Security
# Creates security groups and IAM roles
# Security groups need VPC ID from network module
# IAM roles need S3 bucket ARN from storage module
# -----------------------------------------------------------------------------
module "security" {
  source = "./modules/security"

  # Network dependencies
  vpc_id = module.network.vpc_id

  # S3 dependency (IAM policy grants write access to this bucket)
  reports_bucket_arn = module.storage.reports_bucket_arn

  # Access control
  allowed_ssh_cidr    = var.allowed_ssh_cidr
  allowed_nagios_cidr = var.allowed_nagios_cidr

  # GitHub OIDC configuration
  github_repo              = var.github_repo
  github_actions_role_name = var.github_actions_role_name
  aws_account_id           = var.aws_account_id

  # Tags
  project_name = var.project_name
  environment  = var.environment
}

# -----------------------------------------------------------------------------
# Module: Compute
# Creates EC2 instances using outputs from all other modules
# This runs last because it depends on network, security, and storage
# -----------------------------------------------------------------------------
module "compute" {
  source = "./modules/compute"

  # Network dependencies — where to place the instances
  public_subnet_id = module.network.public_subnet_id
  vpc_id           = module.network.vpc_id

  # Security group IDs from security module
  control_node_sg_id  = module.security.control_node_sg_id
  web_server_sg_id    = module.security.web_server_sg_id
  monitoring_sg_id    = module.security.monitoring_sg_id

  # IAM instance profile from security module
  ec2_instance_profile_name = module.security.ec2_instance_profile_name

  # EC2 configuration
  key_pair_name              = var.key_pair_name
  ubuntu_22_04_ami           = var.ubuntu_22_04_ami
  control_node_instance_type = var.control_node_instance_type
  web_server_instance_type   = var.web_server_instance_type
  monitoring_instance_type   = var.monitoring_instance_type
  ebs_volume_size            = var.ebs_volume_size

  # S3 bucket name for user_data scripts
  reports_bucket_name = var.reports_bucket_name
  aws_region          = var.aws_region

  # Tags
  project_name = var.project_name
  environment  = var.environment
}
