# =============================================================================
# CloudShield — Terraform Variable Declarations
# variables.tf
#
# All input variables for the CloudShield infrastructure.
# Values are provided in terraform.tfvars (which is gitignored).
# See terraform.tfvars.example for the template.
# =============================================================================

# -----------------------------------------------------------------------------
# AWS Core Settings
# -----------------------------------------------------------------------------
variable "aws_region" {
  description = "AWS region for all CloudShield resources"
  type        = string
  default     = "ap-south-1"  # Mumbai — closest to India
}

variable "aws_account_id" {
  description = "Your AWS account ID (12-digit number). Used for IAM trust policies."
  type        = string
}

# -----------------------------------------------------------------------------
# Network / Access Control
# -----------------------------------------------------------------------------
variable "vpc_cidr" {
  description = "CIDR block for the CloudShield VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet (EC2 instances live here)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet (reserved for future use)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "allowed_ssh_cidr" {
  description = <<-EOT
    Your public IP in CIDR notation for SSH access.
    Find your IP at https://checkip.amazonaws.com/
    Example: "203.0.113.42/32"
    WARNING: "0.0.0.0/0" is insecure — only use as placeholder!
  EOT
  type        = string
  default     = "0.0.0.0/0"  # REPLACE with your real IP before applying!

  validation {
    condition     = can(cidrnetmask(var.allowed_ssh_cidr))
    error_message = "allowed_ssh_cidr must be a valid CIDR block (e.g., '1.2.3.4/32')."
  }
}

variable "allowed_nagios_cidr" {
  description = "Your public IP in CIDR notation for Nagios web UI access (port 80)"
  type        = string
  default     = "0.0.0.0/0"  # REPLACE with your real IP before applying!
}

# -----------------------------------------------------------------------------
# EC2 / Compute
# -----------------------------------------------------------------------------
variable "key_pair_name" {
  description = <<-EOT
    Name of an existing EC2 Key Pair in ap-south-1.
    Create at: EC2 Console → Key Pairs → Create key pair
    Download and store the .pem file securely (never commit it!).
  EOT
  type        = string
  default     = "cloudshield-key"
}

variable "ubuntu_22_04_ami" {
  description = <<-EOT
    Ubuntu 22.04 LTS AMI ID for ap-south-1.
    Find the latest with:
    aws ec2 describe-images --owners 099720109477 \
      --filters "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
      --query 'sort_by(Images,&CreationDate)[-1].ImageId' --region ap-south-1
  EOT
  type        = string
  default     = "ami-0f58b397bc5c1f2e8"  # Ubuntu 22.04 LTS ap-south-1 (verify this is current)
}

variable "control_node_instance_type" {
  description = "EC2 instance type for the control-node (runs Ansible, Puppet, Trivy, OpenSCAP)"
  type        = string
  default     = "t2.micro"  # Free tier eligible
}

variable "web_server_instance_type" {
  description = "EC2 instance type for the web-server (runs Nginx, NRPE)"
  type        = string
  default     = "t2.micro"  # Free tier eligible
}

variable "monitoring_instance_type" {
  description = "EC2 instance type for the monitoring-server (runs Nagios Core)"
  type        = string
  default     = "t2.micro"  # Free tier eligible (may be tight for Nagios)
}

variable "ebs_volume_size" {
  description = "Size in GB for root EBS volumes on all EC2 instances"
  type        = number
  default     = 20  # 20 GB to accommodate all tools installed by Ansible
}

# -----------------------------------------------------------------------------
# S3 / Storage
# -----------------------------------------------------------------------------
variable "reports_bucket_name" {
  description = <<-EOT
    S3 bucket name for compliance reports.
    Must be globally unique across all AWS accounts.
    Convention: cloudshield-reports-<your-account-id>
  EOT
  type        = string
}

variable "state_bucket_name" {
  description = <<-EOT
    S3 bucket name for Terraform remote state.
    Must be globally unique across all AWS accounts.
    Convention: cloudshield-tfstate-<your-account-id>
  EOT
  type        = string
}

variable "dynamodb_lock_table" {
  description = "DynamoDB table name for Terraform state locking"
  type        = string
  default     = "cloudshield-tf-lock"
}

# -----------------------------------------------------------------------------
# GitHub / OIDC (for GitHub Actions authentication)
# -----------------------------------------------------------------------------
variable "github_repo" {
  description = <<-EOT
    GitHub repository in format "username/repository-name".
    Used to restrict which GitHub Actions workflows can assume the IAM role.
    Example: "myusername/cloudshield"
  EOT
  type        = string
  default     = "GITHUB_USERNAME/cloudshield"
}

variable "github_actions_role_name" {
  description = "Name for the IAM role that GitHub Actions will assume via OIDC"
  type        = string
  default     = "cloudshield-github-actions-role"
}

# -----------------------------------------------------------------------------
# Tagging
# -----------------------------------------------------------------------------
variable "project_name" {
  description = "Project name tag applied to all AWS resources"
  type        = string
  default     = "CloudShield"
}

variable "environment" {
  description = "Environment tag (lab/dev/prod)"
  type        = string
  default     = "lab"

  validation {
    condition     = contains(["lab", "dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: lab, dev, staging, prod."
  }
}

variable "owner" {
  description = "Owner tag for resource tracking and cost allocation"
  type        = string
  default     = "cloudshield-student"
}
