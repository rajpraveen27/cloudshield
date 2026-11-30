#!/usr/bin/env bash
# =============================================================================
# CloudShield — OpenSCAP CIS Benchmark Scan Script
# scanning/openscap/run_openscap.sh
#
# Runs an Ubuntu 22.04 CIS profile scan locally or over SSH (oscap-ssh)
# and generates XML + HTML reports in /opt/cloudshield/reports.
# =============================================================================
set -euo pipefail

TARGET_HOST="${1:-localhost}"
REPORT_DIR="${2:-/opt/cloudshield/reports}"
SSH_KEY="${3:-$HOME/.ssh/cloudshield-key.pem}"
mkdir -p "$REPORT_DIR"

TIMESTAMP=$(date -u +"%Y%m%dT%H%M%SZ")
XML_OUT="$REPORT_DIR/openscap-results-${TIMESTAMP}.xml"
HTML_OUT="$REPORT_DIR/openscap-report-${TIMESTAMP}.html"

# Locate Ubuntu 22.04 SCAP Security Guide datastream
SSG_FILE=$(find /usr/share/xml/scap/ssg/content/ -name "ssg-ubuntu2204-ds*.xml" 2>/dev/null | head -n 1 || true)
if [[ -z "$SSG_FILE" ]]; then
  SSG_FILE=$(find /usr/share/xml/scap/ssg/content/ -name "ssg-ubuntu*-ds*.xml" 2>/dev/null | head -n 1 || true)
fi

if [[ -z "$SSG_FILE" ]]; then
  echo "[ERROR] No SCAP Security Guide Ubuntu datastream found under /usr/share/xml/scap/ssg/content/"
  exit 1
fi

# Pick CIS Level 1 Server profile if available, otherwise standard profile
PROFILE=$(oscap info "$SSG_FILE" | awk -F: '/Id:.*cis_level1_server/{print $2; exit}' | xargs || true)
if [[ -z "$PROFILE" ]]; then
  PROFILE=$(oscap info "$SSG_FILE" | awk -F: '/Id:.*standard/{print $2; exit}' | xargs || true)
fi

echo "[CloudShield][OpenSCAP] Using datastream: $SSG_FILE"
echo "[CloudShield][OpenSCAP] Using profile: $PROFILE"

# Note: oscap exits with code 2 when any rule fails (expected for partial compliance)
if [[ "$TARGET_HOST" == "localhost" || "$TARGET_HOST" == "127.0.0.1" ]]; then
  oscap xccdf eval --profile "$PROFILE" \
    --results "$XML_OUT" \
    --report "$HTML_OUT" \
    "$SSG_FILE" || [ $? -eq 2 ]
else
  oscap-ssh "ubuntu@${TARGET_HOST}" 22 \
    --ssh-options "-i $SSH_KEY -o StrictHostKeyChecking=no" \
    xccdf eval --profile "$PROFILE" \
    --results "$XML_OUT" \
    --report "$HTML_OUT" \
    "$SSG_FILE" || [ $? -eq 2 ]
fi

cp -f "$XML_OUT" "$REPORT_DIR/openscap-results-latest.xml"
cp -f "$HTML_OUT" "$REPORT_DIR/openscap-report-latest.html"

echo "[CloudShield][OpenSCAP] Scan complete:"
echo "  XML : $XML_OUT"
echo "  HTML: $HTML_OUT"
