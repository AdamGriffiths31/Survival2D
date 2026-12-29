import tempfile
import unittest
from pathlib import Path

from validate_test_run import inspect_log, verify_junit

MARKER = "---- All tests passed! ----"


class LogChecks(unittest.TestCase):
    def test_runtime_error_is_rejected_even_when_suite_reports_success(self):
        errors, _ = inspect_log("ERROR: real game error\n" + MARKER, "runtime", MARKER)
        self.assertEqual(errors, ["ERROR: real game error"])

    def test_missing_success_marker_is_rejected(self):
        errors, _ = inspect_log("Godot started", "runtime", MARKER)
        self.assertTrue(errors)

    def test_known_shutdown_error_only_allowed_after_marker(self):
        leak = "ERROR: 1 resources still in use at exit (run with --verbose for details)."
        self.assertEqual(inspect_log(MARKER + "\n" + leak, "runtime", MARKER), ([], False))
        self.assertEqual(inspect_log(leak + "\n" + MARKER, "runtime", MARKER)[0], [leak])

    def test_cold_theme_retry_is_narrow(self):
        line = "ERROR: res://resources/theme/theme.tres:11 - Parse Error: [ext_resource] referenced non-existent resource at: res://resources/theme/Rockboxcond12.ttf."
        self.assertEqual(inspect_log(line, "import-first"), ([], True))
        self.assertEqual(inspect_log(line, "import-retry")[0], [line])
        other = "ERROR: res://scences/main/main.tscn:11 - Parse Error: [ext_resource] referenced non-existent resource at: res://resources/theme/Rockboxcond12.ttf."
        self.assertEqual(inspect_log(other, "import-first")[0], [other])

    def test_editor_error_is_not_allowed_in_game(self):
        error = 'ERROR: Condition "!tasks.has(p_task)" is true.'
        self.assertEqual(inspect_log(error, "import-retry"), ([], False))
        self.assertEqual(inspect_log(error + "\n" + MARKER, "runtime", MARKER)[0], [error])


class JunitChecks(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.suite = self.root / "test" / "unit" / "nested"
        self.suite.mkdir(parents=True)
        (self.suite / "test_pair.gd").write_text(
            "extends GutTest\nfunc test_one():\n\tpass\nfunc test_two():\n\tpass\n",
            encoding="utf-8",
        )
        self.xml = self.root / "results.xml"

    def tearDown(self):
        self.temp.cleanup()

    def report(self, cases):
        self.xml.write_text(
            '<testsuites tests="%d" failures="0"><testsuite name="test/unit/nested/test_pair.gd" tests="%d" failures="0" skipped="0">%s</testsuite></testsuites>'
            % (len(cases), len(cases), "".join(cases)), encoding="utf-8"
        )

    def case(self, name, status="pass", assertions=1, extra=""):
        return '<testcase classname="test/unit/nested/test_pair.gd" name="%s" status="%s" assertions="%d">%s</testcase>' % (name, status, assertions, extra)

    def test_complete_pass(self):
        self.report([self.case("test_one"), self.case("test_two", assertions=3)])
        self.assertEqual(verify_junit(self.root, "unit", self.xml), (2, 4))

    def test_omitted_test_is_rejected(self):
        self.report([self.case("test_one")])
        with self.assertRaisesRegex(ValueError, "Missing expected tests"):
            verify_junit(self.root, "unit", self.xml)

    def test_pending_test_is_rejected(self):
        self.report([self.case("test_one"), self.case("test_two", status="pending", assertions=0, extra="<skipped/>")])
        with self.assertRaisesRegex(ValueError, "pending test"):
            verify_junit(self.root, "unit", self.xml)

    def test_no_assertion_test_is_rejected(self):
        self.report([self.case("test_one"), self.case("test_two", assertions=0)])
        with self.assertRaisesRegex(ValueError, "no assertions"):
            verify_junit(self.root, "unit", self.xml)

    def test_duplicate_case_is_rejected(self):
        self.report([self.case("test_one"), self.case("test_two"), self.case("test_two")])
        with self.assertRaisesRegex(ValueError, "duplicate tests"):
            verify_junit(self.root, "unit", self.xml)

    def test_misnamed_source_file_still_counts_for_discovery(self):
        (self.suite / "misnamed.gd").write_text("extends GutTest\nfunc test_missed():\n\tpass\n", encoding="utf-8")
        self.report([self.case("test_one"), self.case("test_two")])
        with self.assertRaisesRegex(ValueError, "misnamed.gd::test_missed"):
            verify_junit(self.root, "unit", self.xml)


if __name__ == "__main__":
    unittest.main()
