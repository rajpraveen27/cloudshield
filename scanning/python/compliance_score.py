#!/usr/bin/env python3
"""
CloudShield — Compliance Score Calculator & Summary Report Generator
scanning/python/compliance_score.py

Combines OpenSCAP CIS pass rate (70% weight) and Trivy severity penalty
score (30% weight) into an overall CloudShield compliance percentage, and
writes combined JSON and HTML reports.
"""

import argparse
import datetime
import json
from pathlib import Path
from typing import Any, Dict

from parse_reports import parse_openscap_xml, parse_trivy_json


def compute_compliance_score(trivy_data: Dict[str, Any], openscap_data: Dict[str, Any]) -> Dict[str, Any]:
    """Compute weighted compliance score (0.0 - 100.0) and Nagios status."""
    # OpenSCAP CIS score (0 - 100)
    evaluated = openscap_data.get("evaluated", 0)
    passed = openscap_data.get("counts", {}).get("pass", 0)
    openscap_score = (passed / evaluated * 100.0) if evaluated > 0 else 100.0

    # Trivy score: start at 100, deduct points per finding
    t_counts = trivy_data.get("counts", {})
    penalty = (
        t_counts.get("CRITICAL", 0) * 15
        + t_counts.get("HIGH", 0) * 8
        + t_counts.get("MEDIUM", 0) * 3
        + t_counts.get("LOW", 0) * 1
    )
    trivy_score = max(0.0, 100.0 - penalty)

    # Weighted combined score (70% CIS OpenSCAP, 30% Trivy) if both present
    if openscap_data.get("present") and trivy_data.get("present"):
        overall = round(0.70 * openscap_score + 0.30 * trivy_score, 2)
    elif openscap_data.get("present"):
        overall = round(openscap_score, 2)
    elif trivy_data.get("present"):
        overall = round(trivy_score, 2)
    else:
        overall = 0.0

    if overall >= 80.0:
        status = "OK"
    elif overall >= 60.0:
        status = "WARNING"
    else:
        status = "CRITICAL"

    return {
        "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "overall_score": overall,
        "status": status,
        "openscap_score": round(openscap_score, 2),
        "trivy_score": round(trivy_score, 2),
        "openscap_summary": openscap_data.get("counts", {}),
        "trivy_summary": t_counts,
        "failed_cis_rules": openscap_data.get("failed_rules", [])[:20],
        "top_trivy_findings": trivy_data.get("findings", [])[:20],
    }


def render_html_report(report: Dict[str, Any]) -> str:
    """Render a standalone HTML compliance summary report."""
    status_color = {"OK": "#16a34a", "WARNING": "#d97706", "CRITICAL": "#dc2626"}.get(
        report["status"], "#6b7280"
    )
    trivy = report["trivy_summary"]
    oscap = report["openscap_summary"]
    oscap_details = f"Pass: {oscap.get('pass', 0)}, Fail: {oscap.get('fail', 0)}"
    trivy_details = (
        f"CRITICAL: {trivy.get('CRITICAL', 0)}, "
        f"HIGH: {trivy.get('HIGH', 0)}, "
        f"MEDIUM: {trivy.get('MEDIUM', 0)}"
    )

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>CloudShield Compliance Report</title>
  <style>
    body {{ font-family: Arial, sans-serif; margin: 2rem; background: #f8fafc; color: #0f172a; }}
    .card {{
      background: #fff; border-radius: 8px; padding: 1.5rem;
      margin-bottom: 1rem; box-shadow: 0 1px 3px rgba(0,0,0,0.1);
    }}
    .badge {{
      display: inline-block; padding: 0.35rem 0.75rem; border-radius: 999px;
      color: #fff; font-weight: bold; background: {status_color};
    }}
    table {{ width: 100%; border-collapse: collapse; margin-top: 0.75rem; }}
    th, td {{ border: 1px solid #e2e8f0; padding: 0.5rem 0.75rem; text-align: left; }}
    th {{ background: #f1f5f9; }}
  </style>
</head>
<body>
  <div class="card">
    <h1>CloudShield Security &amp; Compliance Summary</h1>
    <p><strong>Generated (UTC):</strong> {report["generated_at"]}</p>
    <p>
      <strong>Overall Compliance Score:</strong> {report["overall_score"]}%
      <span class="badge">{report["status"]}</span>
    </p>
  </div>
  <div class="card">
    <h2>Component Scores</h2>
    <table>
      <tr><th>Scanner</th><th>Score</th><th>Details</th></tr>
      <tr>
        <td>OpenSCAP (CIS Ubuntu 22.04)</td>
        <td>{report["openscap_score"]}%</td>
        <td>{oscap_details}</td>
      </tr>
      <tr>
        <td>Trivy (IaC / FS / Image)</td>
        <td>{report["trivy_score"]}%</td>
        <td>{trivy_details}</td>
      </tr>
    </table>
  </div>
</body>
</html>
"""


def main() -> None:
    parser = argparse.ArgumentParser(description="Compute CloudShield compliance score.")
    parser.add_argument("--trivy", default="/opt/cloudshield/reports/trivy-results-latest.json")
    parser.add_argument("--openscap", default="/opt/cloudshield/reports/openscap-results-latest.xml")
    parser.add_argument("--out-dir", default="/opt/cloudshield/reports")
    args = parser.parse_args()

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    trivy_data = parse_trivy_json(args.trivy)
    openscap_data = parse_openscap_xml(args.openscap)
    report = compute_compliance_score(trivy_data, openscap_data)

    timestamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    json_ts = out_dir / f"compliance-report-{timestamp}.json"
    html_ts = out_dir / f"compliance-report-{timestamp}.html"
    json_latest = out_dir / "compliance-report-latest.json"
    html_latest = out_dir / "compliance-report-latest.html"

    json_content = json.dumps(report, indent=2)
    html_content = render_html_report(report)

    for p in (json_ts, json_latest):
        p.write_text(json_content, encoding="utf-8")
    for p in (html_ts, html_latest):
        p.write_text(html_content, encoding="utf-8")

    print(json_content)


if __name__ == "__main__":
    main()
