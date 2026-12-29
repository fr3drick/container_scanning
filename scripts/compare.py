#!/usr/bin/env python3
"""Compare vulnerability findings from every scanner that has reported.

Reads reports/<name>/{trivy,grype,ecr,operator}.json and skips missing files.
With no arguments it covers both sample apps and writes reports/comparison.md;
"compare.py adhoc" covers only reports/adhoc. Findings are counted once per vulnerability ID,
at the highest severity that scanner gave it, so one CVE affecting several
packages counts once.
"""

import json
import sys
from pathlib import Path

SEVERITIES = ["CRITICAL", "HIGH", "MEDIUM", "LOW", "OTHER"]
APPS = ["vulnerable", "hardened"]


def normalise_severity(value):
    value = (value or "").upper()
    return value if value in SEVERITIES else "OTHER"


def parse_trivy(data):
    for result in data.get("Results") or []:
        for vuln in result.get("Vulnerabilities") or []:
            yield vuln["VulnerabilityID"], vuln.get("Severity")


def parse_grype(data):
    # Grype reports language packages by GHSA ID and lists the CVE as related.
    # Prefer the CVE so the IDs line up with the other scanners.
    for match in data.get("matches") or []:
        vuln = match["vulnerability"]
        ids = [vuln["id"]] + [r["id"] for r in match.get("relatedVulnerabilities") or []]
        yield next((i for i in ids if i.startswith("CVE-")), ids[0]), vuln.get("severity")


def parse_ecr(data):
    findings = data.get("imageScanFindings") or {}
    for finding in findings.get("findings") or []:  # basic scanning
        yield finding["name"], finding.get("severity")
    for finding in findings.get("enhancedFindings") or []:  # Amazon Inspector
        details = finding.get("packageVulnerabilityDetails") or {}
        if "vulnerabilityId" in details:
            yield details["vulnerabilityId"], finding.get("severity")


def parse_operator(data):
    for vuln in (data.get("report") or {}).get("vulnerabilities") or []:
        yield vuln["vulnerabilityID"], vuln.get("severity")


SOURCES = {
    "trivy": ("Trivy", parse_trivy),
    "grype": ("Grype", parse_grype),
    "ecr": ("ECR", parse_ecr),
    "operator": ("Trivy Operator", parse_operator),
}


def collect(pairs):
    """Map each vulnerability ID to the highest severity reported for it."""
    found = {}
    for vuln_id, severity in pairs:
        severity = normalise_severity(severity)
        current = found.get(vuln_id)
        if current is None or SEVERITIES.index(severity) < SEVERITIES.index(current):
            found[vuln_id] = severity
    return found


def load(app_dir):
    results = {}
    for stem, (label, parser) in SOURCES.items():
        path = app_dir / f"{stem}.json"
        if path.exists():
            results[label] = collect(parser(json.loads(path.read_text())))
    return results


def render(app, results):
    lines = [
        f"## {app}",
        "",
        "| Scanner | " + " | ".join(s.title() for s in SEVERITIES) + " | Total | Only here |",
        "|---|" + "---:|" * (len(SEVERITIES) + 2),
    ]
    for label, found in results.items():
        others = set().union(*(set(f) for name, f in results.items() if name != label))
        counts = [sum(1 for s in found.values() if s == sev) for sev in SEVERITIES]
        only = len(set(found) - others) if len(results) > 1 else "-"
        lines.append(f"| {label} | " + " | ".join(map(str, counts)) + f" | {len(found)} | {only} |")
    if len(results) > 1:
        shared = set.intersection(*(set(f) for f in results.values()))
        lines += ["", f"Found by every scanner: {len(shared)}"]
    return "\n".join(lines) + "\n"


def main(names, reports=Path("reports")):
    sections = []
    for app in names or APPS:
        results = load(reports / app)
        if results:
            sections.append(render(app, results))
    if not sections:
        sys.exit("No scan results found; run 'make scan' first.")
    text = "# Scanner comparison\n\nUnique vulnerability IDs per scanner.\n\n" + "\n".join(sections)
    if not names:
        (reports / "comparison.md").write_text(text)
    print(text)


if __name__ == "__main__":
    main(sys.argv[1:])
