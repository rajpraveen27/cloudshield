#!/usr/bin/env python3
"""
CloudShield — Security Report Parser
scanning/python/parse_reports.py

Parses Trivy JSON output and OpenSCAP XCCDF XML output into a normalized
dictionary used by compliance_score.py.
"""

import json
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any, Dict


def parse_trivy_json(trivy_path: str) -> Dict[str, Any]:
    """Parse a Trivy JSON report and count findings by severity."""
    counts = {"CRITICAL": 0, "HIGH": 0, "MEDIUM": 0, "LOW": 0, "UNKNOWN": 0}
    findings = []

    path = Path(trivy_path)
    if not path.exists():
        return {"counts": counts, "total": 0, "findings": findings, "present": False}

    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)

    for result in data.get("Results", []):
        target = result.get("Target", "unknown")
        for vuln in result.get("Vulnerabilities", []) or []:
            sev = vuln.get("Severity", "UNKNOWN").upper()
            counts[sev] = counts.get(sev, 0) + 1
            findings.append({
                "type": "vulnerability",
                "target": target,
                "id": vuln.get("VulnerabilityID"),
                "severity": sev,
                "title": vuln.get("Title", ""),
            })
        for misconf in result.get("Misconfigurations", []) or []:
            sev = misconf.get("Severity", "UNKNOWN").upper()
            counts[sev] = counts.get(sev, 0) + 1
            findings.append({
                "type": "misconfiguration",
                "target": target,
                "id": misconf.get("ID"),
                "severity": sev,
                "title": misconf.get("Title", ""),
            })

    return {
        "counts": counts,
        "total": sum(counts.values()),
        "findings": findings[:50],  # cap summary list for readability
        "present": True,
    }


def parse_openscap_xml(xml_path: str) -> Dict[str, Any]:
    """Parse an OpenSCAP XCCDF results XML file and count rule outcomes."""
    counts = {"pass": 0, "fail": 0, "notapplicable": 0, "notchecked": 0, "error": 0, "other": 0}
    failed_rules = []

    path = Path(xml_path)
    if not path.exists():
        return {"counts": counts, "evaluated": 0, "failed_rules": failed_rules, "present": False}

    tree = ET.parse(path)
    root = tree.getroot()

    # Handle XCCDF 1.1 or 1.2 namespace dynamically
    for elem in root.iter():
        if elem.tag.endswith("rule-result"):
            idref = elem.attrib.get("idref", "unknown")
            result_text = "other"
            for child in elem:
                if child.tag.endswith("result") and child.text:
                    result_text = child.text.strip().lower()
                    break
            if result_text in counts:
                counts[result_text] += 1
            else:
                counts["other"] += 1
            if result_text == "fail":
                failed_rules.append(idref)

    evaluated = counts["pass"] + counts["fail"] + counts["error"]
    return {
        "counts": counts,
        "evaluated": evaluated,
        "failed_rules": failed_rules[:50],
        "present": True,
    }


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Parse Trivy JSON and OpenSCAP XML reports.")
    parser.add_argument("--trivy", default="/opt/cloudshield/reports/trivy-results-latest.json")
    parser.add_argument("--openscap", default="/opt/cloudshield/reports/openscap-results-latest.xml")
    args = parser.parse_args()

    summary = {
        "trivy": parse_trivy_json(args.trivy),
        "openscap": parse_openscap_xml(args.openscap),
    }
    print(json.dumps(summary, indent=2))
