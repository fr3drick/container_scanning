import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import compare


class CompareTests(unittest.TestCase):
    def test_grype_prefers_cve_over_ghsa(self):
        data = {"matches": [
            {"vulnerability": {"id": "GHSA-aaaa", "severity": "High"},
             "relatedVulnerabilities": [{"id": "CVE-2020-1"}]},
            {"vulnerability": {"id": "GHSA-bbbb", "severity": "Low"}, "relatedVulnerabilities": []},
        ]}
        self.assertEqual(compare.collect(compare.parse_grype(data)),
                         {"CVE-2020-1": "HIGH", "GHSA-bbbb": "LOW"})

    def test_duplicate_ids_keep_highest_severity(self):
        pairs = [("CVE-1", "LOW"), ("CVE-1", "CRITICAL"), ("CVE-1", "MEDIUM")]
        self.assertEqual(compare.collect(pairs), {"CVE-1": "CRITICAL"})

    def test_unrecognised_severity_is_other(self):
        self.assertEqual(compare.collect([("CVE-1", "Negligible"), ("CVE-2", None)]),
                         {"CVE-1": "OTHER", "CVE-2": "OTHER"})

    def test_ecr_basic_and_enhanced(self):
        data = {"imageScanFindings": {
            "findings": [{"name": "CVE-1", "severity": "HIGH"}],
            "enhancedFindings": [
                {"severity": "MEDIUM", "packageVulnerabilityDetails": {"vulnerabilityId": "CVE-2"}}],
        }}
        self.assertEqual(compare.collect(compare.parse_ecr(data)), {"CVE-1": "HIGH", "CVE-2": "MEDIUM"})

    def test_trivy_result_without_vulnerabilities(self):
        self.assertEqual(list(compare.parse_trivy({"Results": [{"Target": "x"}]})), [])

    def test_render_counts_unique_and_shared(self):
        text = compare.render("demo", {"Trivy": {"CVE-1": "HIGH", "CVE-2": "LOW"}, "Grype": {"CVE-1": "HIGH"}})
        self.assertIn("| Trivy | 0 | 1 | 0 | 1 | 0 | 2 | 1 |", text)
        self.assertIn("| Grype | 0 | 1 | 0 | 0 | 0 | 1 | 0 |", text)
        self.assertIn("Found by every scanner: 1", text)

    def test_load_skips_missing_reports(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "operator.json"
            path.write_text(json.dumps(
                {"report": {"vulnerabilities": [{"vulnerabilityID": "CVE-1", "severity": "HIGH"}]}}))
            self.assertEqual(compare.load(Path(tmp)), {"Trivy Operator": {"CVE-1": "HIGH"}})


if __name__ == "__main__":
    unittest.main()
