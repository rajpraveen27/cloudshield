# =============================================================================
# Compute Module — Variables
# modules/compute/variables.tf
# =============================================================================

variable "public_subnet_id" {
  description = "ID of the public subnet where EC2 instances are launched"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "control_node_sg_id" {
  description = "Security group ID for the control-node"
  type        = string
}

variable "web_server_sg_id" {
  description = "Security group ID for the web-server"
  type        = string
}

variable "monitoring_sg_id" {
  description = "Security group ID for the monitoring-server"
  type        = string
}

variable "ec2_instance_profile_name" {
  description = "IAM instance profile name to attach to all EC2 instances"
  type        = string
}

variable "key_pair_name" {
  description = "Name of the EC2 key pair for SSH access"
  type        = string
}

variable "ubuntu_22_04_ami" {
  description = "Ubuntu 22.04 LTS AMI ID for ap-south-1"
  type        = string
}

variable "control_node_instance_type" {
  description = "Instance type for control-node"
  type        = string
}

variable "web_server_instance_type" {
  description = "Instance type for web-server"
  type        = string
}

variable "monitoring_instance_type" {
  description = "Instance type for monitoring-server"
  type        = string
}

variable "ebs_volume_size" {
  description = "EBS root volume size in GB"
  type        = number
}

variable "reports_bucket_name" {
  description = "S3 bucket name for compliance reports (used in user_data)"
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
