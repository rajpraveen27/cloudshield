# =============================================================================
# CloudShield — Compute Module — Main
# modules/compute/main.tf
#
# Creates all EC2 instances with security hardening built in:
#   1. control-node  — Ansible, Puppet, Trivy, OpenSCAP
#   2. web-server    — Nginx, NRPE client
#   3. monitoring    — Nagios Core
#
# Security hardening applied to ALL instances:
#   - Encrypted EBS root volumes (gp3, AES-256)
#   - IMDSv2 required (prevents SSRF attacks against metadata service)
#   - IAM instance profile (no hardcoded AWS credentials needed)
#   - User data script: sets up directories and installs base requirements
# =============================================================================

# =============================================================================
# INSTANCE 1: CONTROL NODE
# The "brain" of CloudShield — runs all automation tools
# =============================================================================
resource "aws_instance" "control_node" {
  ami                    = var.ubuntu_22_04_ami
  instance_type          = var.control_node_instance_type
  subnet_id              = var.public_subnet_id
  key_name               = var.key_pair_name
  vpc_security_group_ids = [var.control_node_sg_id]
  iam_instance_profile   = var.ec2_instance_profile_name

  # IMDSv2 — Requires a session token to access instance metadata.
  # This prevents SSRF (Server-Side Request Forgery) attacks where
  # a malicious request could read the instance metadata URL.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"  # Forces IMDSv2
    http_put_response_hop_limit = 1           # Only accessible from the instance itself
  }

  # Root EBS volume — encrypted at rest with AWS-managed key
  root_block_device {
    volume_type           = "gp3"           # Latest generation, better performance
    volume_size           = var.ebs_volume_size
    encrypted             = true            # Encryption at rest
    delete_on_termination = true            # Clean up when instance terminates
  }

  # User data — runs on first boot to set up the instance
  # This is a minimal bootstrap; Ansible does the full configuration
  user_data = base64encode(templatefile("${path.module}/templates/userdata-control.sh", {
    aws_region          = var.aws_region
    reports_bucket_name = var.reports_bucket_name
  }))

  tags = {
    Name = "cloudshield-control-node"
    Role = "control"
  }
}

# =============================================================================
# INSTANCE 2: WEB SERVER
# Target server — Nginx, hardened by Ansible, monitored by Nagios via NRPE
# =============================================================================
resource "aws_instance" "web_server" {
  ami                    = var.ubuntu_22_04_ami
  instance_type          = var.web_server_instance_type
  subnet_id              = var.public_subnet_id
  key_name               = var.key_pair_name
  vpc_security_group_ids = [var.web_server_sg_id]
  iam_instance_profile   = var.ec2_instance_profile_name

  # IMDSv2 required (same as control node)
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Encrypted root volume
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.ebs_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  user_data = base64encode(templatefile("${path.module}/templates/userdata-common.sh", {
    aws_region          = var.aws_region
    reports_bucket_name = var.reports_bucket_name
    node_role           = "web-server"
  }))

  tags = {
    Name = "cloudshield-web-server"
    Role = "web"
  }
}

# =============================================================================
# INSTANCE 3: MONITORING SERVER (Nagios)
# Runs Nagios Core — monitors all other instances via NRPE
# =============================================================================
resource "aws_instance" "monitoring" {
  ami                    = var.ubuntu_22_04_ami
  instance_type          = var.monitoring_instance_type
  subnet_id              = var.public_subnet_id
  key_name               = var.key_pair_name
  vpc_security_group_ids = [var.monitoring_sg_id]
  iam_instance_profile   = var.ec2_instance_profile_name

  # IMDSv2 required
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Encrypted root volume
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.ebs_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  user_data = base64encode(templatefile("${path.module}/templates/userdata-common.sh", {
    aws_region          = var.aws_region
    reports_bucket_name = var.reports_bucket_name
    node_role           = "monitoring"
  }))

  tags = {
    Name = "cloudshield-monitoring-server"
    Role = "monitoring"
  }
}
