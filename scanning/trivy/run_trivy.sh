#!/usr/bin/env bash
# =============================================================================
# CloudShield — Run Trivy Scans (IaC, Filesystem, and Docker Image)
# Outputs JSON and table summaries into scanning/reports/
# =============================================================================
set -euo pipefail

REPO_ROOT="${1:-/opt/cloudshield}"
REPORT_DIR="${2:-/opt/cloudshield/reports}"
mkdir -p "$REPORT_DIR"

TIMESTAMP=$(date -u +"%Y%m%dT%H%M%SZ")

echo "[CloudShield][Trivy] Running IaC config scan on terraform/..."
trivy config --config "$REPO_ROOT/scanning/trivy/trivy.yaml" \
  --format json --output "$REPORT_DIR/trivy-iac-${TIMESTAMP}.json" \
  "$REPO_ROOT/terraform" || true
trivy config --config "$REPO_ROOT/scanning/trivy/trivy.yaml" \
  --format table "$REPO_ROOT/terraform" || true

echo "[CloudShield][Trivy] Running filesystem scan on repo..."
trivy fs --config "$REPO_ROOT/scanning/trivy/trivy.yaml" \
  --format json --output "$REPORT_DIR/trivy-fs-${TIMESTAMP}.json" \
  "$REPO_ROOT" || true

if command -v docker >/dev/null 2>&1; then
  echo "[CloudShield][Trivy] Building and scanning CloudShield sample Docker image..."
  docker build -t cloudshield-web:latest "$REPO_ROOT"
  trivy image --config "$REPO_ROOT/scanning/trivy/trivy.yaml" \
    --format json --output "$REPORT_DIR/trivy-image-${TIMESTAMP}.json" \
    cloudshield-web:latest || true
fi

# Maintain symlink/copy to latest IaC JSON for downstream Python parser
cp -f "$REPORT_DIR/trivy-iac-${TIMESTAMP}.json" "$REPORT_DIR/trivy-results-latest.json"
echo "[CloudShield][Trivy] Scans complete. Reports saved to $REPORT_DIR"
