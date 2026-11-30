#!/usr/bin/env python3
"""
CloudShield — Custom Nagios Compliance Check Plugin
monitoring/nagios/check_cloudshield_compliance.py

Reads the latest compliance report from S3 (or local fallback file) and
returns standard Nagios exit codes:
  0 = OK (>= 80%)
  1 = WARNING (60% - 79.99%)
  2 = CRITICAL (< 60%)
  3 = UNKNOWN (report missing or unreadable)
"""

import argparse
import json
import sys
from pathlib import Path

try:
    import boto3
except ImportError:
    boto3 = None


def load_report_from_s3(bucket: str, key: str, region: str) -> dict:
    if boto3 is None:
        raise RuntimeError("boto3 is not installed")
    s3 = boto3.client("s3", region_name=region)
    obj = s3.get_object(Bucket=bucket, Key=key)
    return json.loads(obj["Body"].read().decode("utf-8"))


def load_report_from_file(path: str) -> dict:
    return json.loads(Path(path).read_text(encoding="utf-8"))


def main() -> int:
    parser = argparse.ArgumentParser(description="Nagios plugin for CloudShield compliance score.")
    parser.add_argument("--bucket", default="cloudshield-reports-506318771000")
    parser.add_argument("--key", default="latest/compliance-report-latest.json")
    parser.add_argument("--region", default="ap-south-1")
    parser.add_argument("--local-file", default="/opt/cloudshield/reports/compliance-report-latest.json")
    args = parser.parse_args()

    report = None
    try:
        report = load_report_from_s3(args.bucket, args.key, args.region)
    except Exception:
        if Path(args.local_file).exists():
            try:
                report = load_report_from_file(args.local_file)
            except Exception as exc:
                print(f"UNKNOWN - Failed to parse local compliance report: {exc}")
                return 3
        else:
            print("UNKNOWN - Compliance report not found in S3 or local disk")
            return 3

    score = float(report.get("overall_score", 0.0))
    openscap_score = report.get("openscap_score", "N/A")
    trivy_score = report.get("trivy_score", "N/A")
    perfdata = f"compliance_score={score}%;80:;60:;0;100"

    if score >= 80.0:
        print(f"OK - CloudShield compliance score is {score}% (OpenSCAP: {openscap_score}%, Trivy: {trivy_score}%) | {perfdata}")
        return 0
    if score >= 60.0:
        print(f"WARNING - CloudShield compliance score is {score}% (OpenSCAP: {openscap_score}%, Trivy: {trivy_score}%) | {perfdata}")
        return 1
    print(f"CRITICAL - CloudShield compliance score is {score}% (OpenSCAP: {openscap_score}%, Trivy: {trivy_score}%) | {perfdata}")
    return 2


if __name__ == "__main__":
    sys.exit(main())
