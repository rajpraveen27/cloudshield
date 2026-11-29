#!/bin/bash
# =============================================================================
# CloudShield — Control Node User Data Script
# modules/compute/templates/userdata-control.sh
#
# This script runs ONCE on first boot of the control-node.
# It performs minimal bootstrapping; Ansible does the full configuration.
#
# Purpose:
#   - Update apt cache and install base packages
#   - Create CloudShield directory structure
#   - Configure IMDSv2 (enforced by Terraform metadata_options block above)
#   - Set hostname
# =============================================================================
set -euxo pipefail  # Exit on error, undefined var, pipe failure; print commands

# --- Set hostname for easy identification ---
hostnamectl set-hostname cloudshield-control-node

# --- Update package cache (don't upgrade to avoid long boot time) ---
apt-get update -qq

# --- Install base packages needed before Ansible runs ---
apt-get install -y -qq \
    python3 \
    python3-pip \
    python3-boto3 \
    awscli \
    git \
    curl \
    wget \
    unzip \
    jq \
    net-tools

# --- Create CloudShield directory structure ---
mkdir -p /opt/cloudshield/{scanning/{trivy,openscap,python},reports,puppet,demo}
mkdir -p /var/log/cloudshield

# --- Store environment variables for scripts ---
cat > /opt/cloudshield/env.sh << 'ENVEOF'
#!/bin/bash
# CloudShield environment variables — sourced by all scripts
export CLOUDSHIELD_REPORTS_BUCKET="${reports_bucket_name}"
export CLOUDSHIELD_AWS_REGION="${aws_region}"
export CLOUDSHIELD_REPORTS_DIR="/opt/cloudshield/reports"
ENVEOF
chmod 644 /opt/cloudshield/env.sh

# --- Log successful bootstrapping ---
echo "CloudShield control-node bootstrap complete at $(date)" >> /var/log/cloudshield/bootstrap.log
echo "Bucket: ${reports_bucket_name}" >> /var/log/cloudshield/bootstrap.log
echo "Region: ${aws_region}" >> /var/log/cloudshield/bootstrap.log
