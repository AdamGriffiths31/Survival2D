"""Fail the test run on unexpected Godot errors or incomplete GUT results."""
import argparse
from collections import Counter
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
TEST_METHOD = re.compile(r"^func\s+(test_[A-Za-z0-9_]+)\s*\(", re.MULTILINE)
INNER_TEST = re.compile(r"^[ \t]+func\s+test_[A-Za-z0-9_]+\s*\(", re.MULTILINE)
EDITOR_ERRORS = {
    'ERROR: Do not use progress dialog (task) while flushing the message queue or using call_deferred()!',
    'ERROR: Condition "!tasks.has(p_task)" is true. Returning: canceled',
    'ERROR: Condition "!tasks.has(p_task)" is true.',
}
IMPORT_PATH = (
    r"(?:res://\.godot/imported/(?:ui\.png-[0-9a-f]{32}\.ctex|"
    r"Rockboxcond12\.ttf-[0-9a-f]{32}\.fontdata)|"
    r"res://assets/ui/ui\.png|res://resources/theme/Rockboxcond12\.ttf|"
    r"res://resources/theme/theme\.tres)"
)
BOOTSTRAP_ERRORS = [
    re.compile(r"ERROR: Unable to open file: res://\.godot/imported/ui\.png-[0-9a-f]{32}\.ctex\."),
    re.compile(r"ERROR: Cannot open file 'res://\.godot/imported/Rockboxcond12\.ttf-[0-9a-f]{32}\.fontdata'\."),
    re.compile(r"ERROR: Failed loading resource: " + IMPORT_PATH + r"\. Make sure resources have been imported by opening the project in the editor at least once\."),
    re.compile(r"ERROR: res://resources/theme/theme\.tres:\d+ - Parse Error: \[ext_resource\] referenced non-existent resource at: res://(?:assets/ui/ui\.png|resources/theme/Rockboxcond12\.ttf)\."),
    re.compile(r"ERROR: Error loading custom project theme 'res://resources/theme/theme\.tres'"),
]
# Existing Godot 4.4 shutdown diagnostics. Only allow these after a
# successful terminal marker, never during gameplay or resource loading.
SHUTDOWN_ERRORS = [
    re.compile(r"ERROR: \d+ resources still in use at exit \(run with --verbose for details\)\."),
    re.compile(r"ERROR: \d+ RID allocations of type '[A-Za-z0-9_:<> ,]+' were leaked at exit\."),
]


def inspect_log(text, phase, marker=None):
    """Return unexpected errors and whether the known cold import needs retry."""
    unexpected = []
    retry = False
    completed = False
    for raw in text.splitlines():
        line = ANSI.sub("", raw).strip()
        if marker and line == marker:
            completed = True
        if not (line.startswith(("ERROR:", "SCRIPT ERROR:")) or "Parse Error" in line):
            continue
        if phase.startswith("import") and line in EDITOR_ERRORS:
            continue
        if phase == "import-first" and any(p.fullmatch(line) for p in BOOTSTRAP_ERRORS):
            retry = True
            continue
        if phase == "runtime" and completed and any(p.fullmatch(line) for p in SHUTDOWN_ERRORS):
            continue
        unexpected.append(line)
    if phase == "runtime" and marker and not completed:
        unexpected.append("Missing success marker: " + marker)
    return unexpected, retry


def expected_tests(root, suite):
    expected = Counter()
    base = root / "test" / suite
    for path in sorted(base.rglob("*.gd")):
        text = path.read_text(encoding="utf-8-sig")
        if INNER_TEST.search(text):
            raise ValueError("Nested GUT test discovery is not supported: " + str(path))
        for name in TEST_METHOD.findall(text):
            expected[(path.relative_to(root).as_posix(), name)] += 1
    if not expected:
        raise ValueError("No source test methods found in " + str(base))
    duplicates = [key for key, count in expected.items() if count != 1]
    if duplicates:
        raise ValueError("Duplicate source test methods: " + str(duplicates))
    return expected


def verify_junit(root, suite, xml_path):
    """Validate executed test identity, status and assertion count against source."""
    expected = expected_tests(root, suite)
    report = ET.parse(xml_path).getroot()
    if report.tag != "testsuites":
        raise ValueError("Expected GUT JUnit testsuites root")
    errors = []
    actual = Counter()
    assertions = 0
    for group in report.findall("testsuite"):
        cases = group.findall("testcase")
        if int(group.get("tests", "-1")) != len(cases):
            errors.append("Mismatched testsuite count: " + group.get("name", "?"))
        if int(group.get("failures", "0")) or int(group.get("errors", "0")) or int(group.get("skipped", "0")):
            errors.append("Failing, errored or skipped tests in " + group.get("name", "?"))
        for case in cases:
            path = case.get("classname", "").replace("\\", "/")
            if path.startswith("res://"):
                path = path[6:]
            key = (path, case.get("name", ""))
            actual[key] += 1
            count = int(case.get("assertions", "0"))
            if case.get("status") != "pass" or any(case.find(tag) is not None for tag in ("failure", "error", "skipped")):
                errors.append("Non-passing or pending test: %s::%s" % key)
            if count <= 0:
                errors.append("Test executed no assertions: %s::%s" % key)
            assertions += count
    count = sum(actual.values())
    if int(report.get("tests", "-1")) != count or int(report.get("failures", "0")):
        errors.append("Mismatched or failing JUnit totals")
    missing = expected - actual
    unexpected = actual - expected
    if missing:
        errors.append("Missing expected tests (%d): %s" % (sum(missing.values()), ", ".join("%s::%s" % k for k in sorted(missing))))
    if unexpected:
        errors.append("Unexpected or duplicate tests: " + ", ".join("%s::%s" % k for k in sorted(unexpected)))
    if errors:
        raise ValueError("\n".join(errors))
    return count, assertions


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command")
    log = commands.add_parser("log")
    log.add_argument("--phase", required=True, choices=["import-first", "import-retry", "runtime"])
    log.add_argument("--marker")
    log.add_argument("paths", nargs="+", type=Path)
    junit = commands.add_parser("junit")
    junit.add_argument("--root", required=True, type=Path)
    junit.add_argument("--suite", required=True, choices=["unit", "integration"])
    junit.add_argument("report", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "log":
            retry = False
            if args.phase == "runtime" and not args.marker:
                raise ValueError("Runtime log validation requires a success marker")
            for path in args.paths:
                errors, needs_retry = inspect_log(path.read_text(encoding="utf-8-sig", errors="replace"), args.phase, args.marker)
                if errors:
                    raise ValueError(str(path) + ":\n" + "\n".join(errors))
                retry = retry or needs_retry
            if retry:
                print("Known cold custom-theme import error; retry required.")
                return 2
            return 0
        if args.command == "junit":
            count, assertions = verify_junit(args.root, args.suite, args.report)
            print("gut-%s: %d passing tests, %d assertions" % (args.suite, count, assertions))
            return 0
        parser.error("Choose log or junit")
    except (OSError, ValueError, ET.ParseError) as err:
        print("Test validation failed: " + str(err), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
