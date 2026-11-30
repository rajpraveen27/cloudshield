#!/usr/bin/env python3
"""
CloudShield — Upload Compliance Reports to S3
scanning/python/upload_to_s3.py

Uploads timestamped and latest JSON/HTML compliance reports to the CloudShield
S3 reports bucket using the EC2 IAM Instance Profile (no hardcoded keys).
"""

import argparse
import datetime
from pathlib import Path

import boto3


def upload_reports(reports_dir: str, bucket: str, region: str) -> None:
    s3 = boto3.client("s3", region_name=region)
    timestamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y/%m/%d/%H%M%S")
    base_dir = Path(reports_dir)

    files_to_upload = [
        ("compliance-report-latest.json", "application/json"),
        ("compliance-report-latest.html", "text/html"),
        ("trivy-results-latest.json", "application/json"),
        ("openscap-results-latest.xml", "application/xml"),
        ("openscap-report-latest.html", "text/html"),
    ]

    for filename, content_type in files_to_upload:
        local_path = base_dir / filename
        if not local_path.exists():
            print(f"[SKIP] {local_path} not found")
            continue

        # Upload both timestamped archive key and latest/ key
        archive_key = f"archive/{timestamp}/{filename}"
        latest_key = f"latest/{filename}"
        for key in (archive_key, latest_key):
            s3.upload_file(
                str(local_path),
                bucket,
                key,
                ExtraArgs={"ContentType": content_type, "ServerSideEncryption": "AES256"},
            )
            print(f"[UPLOADED] s3://{bucket}/{key}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Upload CloudShield compliance reports to S3.")
    parser.add_argument("--reports-dir", default="/opt/cloudshield/reports")
    parser.add_argument("--bucket", default="cloudshield-reports-506318771000")
    parser.add_argument("--region", default="ap-south-1")
    args = parser.parse_args()

    upload_reports(args.reports_dir, args.bucket, args.region)


if __name__ == "__main__":
    main()
