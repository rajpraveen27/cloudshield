# =============================================================================
# CloudShield — Security Module — Main
# modules/security/main.tf
#
# Creates all security-related resources:
#   1. Security Groups (one per EC2 instance with least-privilege rules)
#   2. IAM Role + Instance Profile (for EC2 → S3 access, no hardcoded creds)
#   3. IAM Policy (minimal S3 write access to reports bucket only)
#   4. GitHub Actions OIDC Provider + Role (for CI/CD — no long-lived keys)
# =============================================================================

# =============================================================================
# SECTION 1: SECURITY GROUPS
# Each EC2 instance gets its own security group with minimal permissions.
# This follows the principle of least privilege.
# =============================================================================

# -----------------------------------------------------------------------------
# Control Node Security Group
# Ports needed: SSH from your IP, all outbound (to reach other servers)
# -----------------------------------------------------------------------------
resource "aws_security_group" "control_node" {
  name        = "cloudshield-control-node-sg"
  description = "Security group for control-node (Ansible/Puppet/Trivy/OpenSCAP)"
  vpc_id      = var.vpc_id

  # Inbound: SSH from your IP only
  ingress {
    description = "SSH from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Inbound: NRPE from monitoring server only
  ingress {
    description     = "NRPE from monitoring server only"
    from_port       = 5666
    to_port         = 5666
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  # Outbound: All traffic allowed (needs internet for package downloads, AWS API)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # -1 means all protocols
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloudshield-control-node-sg"
  }
}

# -----------------------------------------------------------------------------
# Web Server Security Group
# Ports needed: SSH from control-node, HTTP/HTTPS from anywhere, NRPE from monitoring
# -----------------------------------------------------------------------------
resource "aws_security_group" "web_server" {
  name        = "cloudshield-web-server-sg"
  description = "Security group for web-server (Nginx + NRPE)"
  vpc_id      = var.vpc_id

  # Inbound: SSH from admin IP (for initial setup and debugging)
  ingress {
    description = "SSH from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Inbound: HTTP from anywhere (web server must be publicly accessible)
  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Inbound: HTTPS from anywhere
  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Inbound: NRPE from monitoring server ONLY (uses security group reference)
  # This is better than using an IP — it auto-updates if monitoring IP changes
  ingress {
    description     = "NRPE from monitoring server only"
    from_port       = 5666
    to_port         = 5666
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring.id]
  }

  # Outbound: All traffic (package updates, AWS API calls via instance profile)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloudshield-web-server-sg"
  }
}

# -----------------------------------------------------------------------------
# Monitoring Server Security Group (Nagios)
# Ports needed: SSH from your IP, HTTP (Nagios UI) from your IP
# -----------------------------------------------------------------------------
resource "aws_security_group" "monitoring" {
  name        = "cloudshield-monitoring-sg"
  description = "Security group for monitoring-server (Nagios Core)"
  vpc_id      = var.vpc_id

  # Inbound: SSH from admin IP
  ingress {
    description = "SSH from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Inbound: Nagios web UI on port 80 — restricted to your IP only
  # (Nagios has user/password auth, but we also restrict by IP for security)
  ingress {
    description = "Nagios web UI from admin IP only"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.allowed_nagios_cidr]
  }

  # Outbound: All traffic (needs to reach target servers for NRPE checks)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloudshield-monitoring-sg"
  }
}

# =============================================================================
# SECTION 2: IAM ROLE FOR EC2 INSTANCES
# Instead of hardcoding AWS credentials, EC2 instances use an IAM Role.
# The role grants ONLY the permissions needed (S3 write to reports bucket).
# =============================================================================

# Trust policy — defines WHICH service can assume this role
# EC2 service is the principal (the instances, not users)
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# The IAM Role itself
resource "aws_iam_role" "ec2_role" {
  name               = "cloudshield-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
  description        = "IAM role for CloudShield EC2 instances - grants S3 access for report uploads"

  tags = {
    Name = "cloudshield-ec2-role"
  }
}

# Permission policy — WHAT the role can do
# Minimal: only write to the specific reports bucket (not all S3!)
data "aws_iam_policy_document" "ec2_s3_policy" {
  # Allow uploading reports to the reports bucket
  statement {
    effect = "Allow"
    actions = [
      "s3:PutObject",    # Upload files
      "s3:PutObjectAcl", # Set object permissions
      "s3:GetObject",    # Download existing reports
      "s3:ListBucket",   # List bucket contents (needed for sync)
      "s3:DeleteObject", # Allow cleanup of old reports
    ]
    resources = [
      var.reports_bucket_arn,        # The bucket itself (for ListBucket)
      "${var.reports_bucket_arn}/*", # All objects within the bucket
    ]
  }
}

# Create the policy resource
resource "aws_iam_role_policy" "ec2_s3_policy" {
  name   = "cloudshield-ec2-s3-reports-policy"
  role   = aws_iam_role.ec2_role.id
  policy = data.aws_iam_policy_document.ec2_s3_policy.json
}

# Instance Profile — the "wrapper" that lets EC2 use the role
# (IAM Roles can't be directly attached to EC2; Instance Profiles can)
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "cloudshield-ec2-profile"
  role = aws_iam_role.ec2_role.name

  tags = {
    Name = "cloudshield-ec2-profile"
  }
}

# =============================================================================
# SECTION 3: GITHUB ACTIONS OIDC PROVIDER
# This allows GitHub Actions workflows to authenticate to AWS without
# long-lived access keys stored in GitHub Secrets.
#
# How it works:
#   1. GitHub Actions generates a JWT token signed by GitHub
#   2. AWS verifies the token with GitHub's OIDC endpoint
#   3. If valid, AWS issues temporary credentials via STS
#   4. The workflow uses those credentials (expire after 1 hour)
# =============================================================================

# GitHub's OIDC provider — tells AWS to trust tokens from GitHub
resource "aws_iam_openid_connect_provider" "github_actions" {
  url = "https://token.actions.githubusercontent.com"

  # Client ID that GitHub uses when talking to AWS
  client_id_list = ["sts.amazonaws.com"]

  # GitHub's OIDC thumbprint (SHA-1 of their TLS certificate)
  # This value is stable and provided by GitHub documentation
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = {
    Name = "cloudshield-github-oidc"
  }
}

# Trust policy for the GitHub Actions IAM role
# This restricts which GitHub repo (and branch) can assume this role
data "aws_iam_policy_document" "github_actions_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"] # OIDC assumption

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github_actions.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # CRITICAL: Only allow specific repo to assume this role
    # Supports both classic ("repo:owner/repo:*") and GitHub immutable ID
    # format introduced July 2026 ("repo:owner@id/repo@id:*")
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = concat(
        ["repo:${var.github_repo}:*"],
        length(split("/", var.github_repo)) == 2 ? [
          "repo:${split("/", var.github_repo)[0]}@*/${split("/", var.github_repo)[1]}@*:*",
        ] : []
      )
    }
  }
}

# The IAM role that GitHub Actions assumes
resource "aws_iam_role" "github_actions_role" {
  name               = var.github_actions_role_name
  assume_role_policy = data.aws_iam_policy_document.github_actions_assume_role.json
  description        = "IAM role for GitHub Actions OIDC - used for Terraform deployments"

  tags = {
    Name = "cloudshield-github-actions-role"
  }
}

# Permissions for GitHub Actions: Terraform needs broad access to manage infra
# In production, scope this down to specific resources
data "aws_iam_policy_document" "github_actions_policy" {
  # EC2 permissions (create/manage instances, security groups, key pairs)
  statement {
    effect    = "Allow"
    actions   = ["ec2:*"]
    resources = ["*"]
  }

  # VPC/networking permissions
  statement {
    effect    = "Allow"
    actions   = ["vpc:*"]
    resources = ["*"]
  }

  # IAM permissions (Terraform needs to create IAM resources)
  statement {
    effect    = "Allow"
    actions   = ["iam:*"]
    resources = ["*"]
  }

  # S3 permissions (manage buckets, state file, reports)
  statement {
    effect    = "Allow"
    actions   = ["s3:*"]
    resources = ["*"]
  }

  # DynamoDB permissions (Terraform state locking)
  statement {
    effect    = "Allow"
    actions   = ["dynamodb:*"]
    resources = ["*"]
  }

  # STS permissions (get caller identity, assume roles)
  statement {
    effect    = "Allow"
    actions   = ["sts:GetCallerIdentity"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "github_actions_policy" {
  name   = "cloudshield-github-actions-policy"
  role   = aws_iam_role.github_actions_role.id
  policy = data.aws_iam_policy_document.github_actions_policy.json
}
