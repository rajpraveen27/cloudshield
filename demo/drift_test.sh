#!/usr/bin/env bash
# =============================================================================
# CloudShield — Configuration Drift & Auto-Remediation Demo
# demo/drift_test.sh
#
# Demonstrates:
#   1. Deliberately introducing configuration drift (enabling root SSH login
#      and stopping auditd).
#   2. Running Puppet masterless (puppet apply) to detect & remediate drift.
#   3. Re-running compliance scoring and Nagios compliance plugin.
# =============================================================================
set -euo pipefail

PUPPET_DIR="${1:-/opt/cloudshield/puppet}"
REPORT_DIR="${2:-/opt/cloudshield/reports}"

echo "================================================================="
echo " CloudShield Drift & Auto-Remediation Demo"
echo "================================================================="

echo "[1/5] Ensuring baseline Puppet state & checking SSH/auditd:"
if [[ ! -f /etc/ssh/sshd_config.d/99-cloudshield-hardening.conf ]]; then
  sudo puppet apply --modulepath="$PUPPET_DIR/modules" "$PUPPET_DIR/manifests/site.pp"
fi
grep -E "^PermitRootLogin" /etc/ssh/sshd_config.d/99-cloudshield-hardening.conf || true
systemctl is-active auditd || true

echo ""
echo "[2/5] Simulating configuration drift (PermitRootLogin yes, stopping auditd)..."
sudo sed -i 's/PermitRootLogin no/PermitRootLogin yes/' /etc/ssh/sshd_config.d/99-cloudshield-hardening.conf
sudo systemctl stop auditd || true

echo "Drift introduced:"
grep -E "^PermitRootLogin" /etc/ssh/sshd_config.d/99-cloudshield-hardening.conf || true
systemctl is-active auditd || echo "auditd is STOPPED (drift!)"

echo ""
echo "[3/5] Running Puppet drift enforcement (puppet apply)..."
sudo puppet apply --modulepath="$PUPPET_DIR/modules" "$PUPPET_DIR/manifests/site.pp"

echo ""
echo "[4/5] Verifying Puppet remediated all drift:"
grep -E "^PermitRootLogin" /etc/ssh/sshd_config.d/99-cloudshield-hardening.conf
systemctl is-active auditd

echo ""
echo "[5/5] Checking CloudShield compliance score & Nagios plugin output:"
if [[ -f "$REPORT_DIR/compliance-report-latest.json" ]]; then
  python3 /opt/cloudshield/monitoring/nagios/check_cloudshield_compliance.py --local-file "$REPORT_DIR/compliance-report-latest.json" || true
else
  echo "Run scanning/python/compliance_score.py first to generate a report."
fi

echo "================================================================="
echo " Drift Demo Complete!"
echo "================================================================="
