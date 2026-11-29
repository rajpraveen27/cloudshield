#!/bin/bash
# =============================================================================
# CloudShield — Common Node User Data Script
# modules/compute/templates/userdata-common.sh
#
# Used by web-server and monitoring-server instances.
# Sets hostname, installs base packages, creates directory structure.
# Full configuration is applied by Ansible playbooks.
# =============================================================================
set -euxo pipefail

# --- Set hostname based on the role variable passed from Terraform ---
hostnamectl set-hostname "cloudshield-${node_role}"

# --- Update package cache ---
apt-get update -qq

# --- Install base packages ---
apt-get install -y -qq \
    python3 \
    python3-pip \
    awscli \
    curl \
    wget \
    unzip \
    jq \
    net-tools

# --- Create CloudShield directory ---
mkdir -p /opt/cloudshield/{logs,reports}
mkdir -p /var/log/cloudshield

# --- Store environment variables ---
cat > /opt/cloudshield/env.sh << 'ENVEOF'
#!/bin/bash
export CLOUDSHIELD_REPORTS_BUCKET="${reports_bucket_name}"
export CLOUDSHIELD_AWS_REGION="${aws_region}"
export CLOUDSHIELD_NODE_ROLE="${node_role}"
ENVEOF
chmod 644 /opt/cloudshield/env.sh

# --- Log bootstrap ---
echo "CloudShield ${node_role} bootstrap complete at $(date)" >> /var/log/cloudshield/bootstrap.log
