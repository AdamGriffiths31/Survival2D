#!/usr/bin/env bash
# Run strict Desert Survival tests and smoke checks.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
PYTHON_BIN="${PYTHON:-}"
LOG_DIR="$ROOT/tmp/logs"
VALIDATOR="$ROOT/test/tools/validate_test_run.py"
SUITE="${1:-all}"
if [[ "$#" -gt 1 ]]; then
	echo "Usage: $0 [all|unit|integration|smoke]" >&2
	exit 2
fi
case "$SUITE" in
	all|unit|integration|smoke) ;;
	-h|--help) echo "Usage: $0 [all|unit|integration|smoke]"; exit 0 ;;
	*) echo "Usage: $0 [all|unit|integration|smoke]" >&2; exit 2 ;;
esac
mkdir -p "$LOG_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
	echo "Godot 4.4 was not found. Set GODOT to the Godot 4.4 binary." >&2
	exit 1
fi
if [[ -z "$PYTHON_BIN" ]]; then
	if command -v python3 >/dev/null 2>&1; then
		PYTHON_BIN=python3
	else
		PYTHON_BIN=python
	fi
fi
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1 && [[ ! -x "$PYTHON_BIN" ]]; then
	echo "Python 3 was not found. Set PYTHON to the Python 3 binary." >&2
	exit 1
fi

"$PYTHON_BIN" -B -m unittest discover -s "$ROOT/test/tools" -p 'test_*.py'

import_project() {
	local log="$LOG_DIR/gut-import.log"
	local console="$LOG_DIR/gut-import-console.log"
	local status=0
	local validation=0
	rm -f -- "$log" "$console"
	timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --import --log-file "$log" </dev/null >"$console" 2>&1 || status=$?
	if [[ "$status" -ne 0 ]]; then
		cat "$console" >&2
		return 1
	fi
	"$PYTHON_BIN" -B "$VALIDATOR" log --phase import-first "$log" "$console" || validation=$?
	if [[ "$validation" -eq 2 ]]; then
		log="$LOG_DIR/gut-import-retry.log"
		console="$LOG_DIR/gut-import-retry-console.log"
		rm -f -- "$log" "$console"
		timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --import --log-file "$log" </dev/null >"$console" 2>&1 || status=$?
		if [[ "$status" -ne 0 ]]; then
			cat "$console" >&2
			return 1
		fi
		"$PYTHON_BIN" -B "$VALIDATOR" log --phase import-retry "$log" "$console"
	elif [[ "$validation" -ne 0 ]]; then
		return 1
	fi
}

run_gut() {
	local suite="$1"
	shift
	local name="gut-$suite"
	local log="$LOG_DIR/$name.log"
	local console="$LOG_DIR/$name-console.log"
	local report="$LOG_DIR/$name.xml"
	local status=0
	# Never accept reports left behind by a previous or interrupted run.
	rm -f -- "$log" "$console" "$report"
	timeout 180 "$GODOT_BIN" --headless --fixed-fps 60 --path "$ROOT" --log-file "$log" \
		-s res://addons/gut/gut_cmdln.gd -gconfig= -ginclude_subdirs -gexit -gdisable_colors \
		"-gjunit_xml_file=res://tmp/logs/$name.xml" "$@" </dev/null >"$console" 2>&1 || status=$?
	if [[ "$status" -ne 0 ]]; then
		tail -n 100 "$console" >&2
		echo "Godot exited $status for $name. See $log" >&2
		return 1
	fi
	local log_status=0
	local report_status=0
	"$PYTHON_BIN" -B "$VALIDATOR" log --phase runtime --marker "---- All tests passed! ----" "$log" "$console" || log_status=$?
	# Expected source inventory is derived from the suite name, independently
	# of GUT's command-line filters. Missing/pending/zero-assertion tests fail.
	"$PYTHON_BIN" -B "$VALIDATOR" junit --root "$ROOT" --suite "$suite" "$report" || report_status=$?
	[[ "$log_status" -eq 0 && "$report_status" -eq 0 ]]
}

run_smoke() {
	local name="$1"
	local marker="$2"
	local seconds="$3"
	shift 3
	local log="$LOG_DIR/$name.log"
	local console="$LOG_DIR/$name-console.log"
	local status=0
	rm -f -- "$log" "$console"
	timeout "$seconds" "$GODOT_BIN" --headless --fixed-fps 60 --path "$ROOT" --log-file "$log" "$@" </dev/null >"$console" 2>&1 || status=$?
	if [[ "$status" -ne 0 ]]; then
		tail -n 80 "$console" >&2
		echo "Godot exited $status for $name. See $log" >&2
		return 1
	fi
	"$PYTHON_BIN" -B "$VALIDATOR" log --phase runtime --marker "$marker" "$log" "$console"
	echo "$name: passed"
}

run_exported_pack_smoke() {
	# --export-pack writes project data only, so Android templates are not required.
	local pack_dir="$ROOT/tmp/export"
	local pack="$pack_dir/desert-survival.pck"
	local export_log="$LOG_DIR/export-pack.log"
	local export_console="$LOG_DIR/export-pack-console.log"
	local log="$LOG_DIR/exported-pack.log"
	local console="$LOG_DIR/exported-pack-console.log"
	local status=0
	mkdir -p "$pack_dir"
	rm -f -- "$pack" "$export_log" "$export_console" "$log" "$console"
	timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --export-pack "Android Debug" "$pack" --log-file "$export_log" </dev/null >"$export_console" 2>&1 || status=$?
	if [[ "$status" -ne 0 || ! -f "$pack" ]]; then
		if grep -Eqi "export template|No export template" "$export_log" "$export_console"; then
			echo "exported-pack: skipped (export templates unavailable)"
			return 0
		fi
		tail -n 80 "$export_console" >&2
		echo "Godot exited $status while exporting the resource pack. See $export_log" >&2
		return 1
	fi
	if grep -E "ERROR:|SCRIPT ERROR:|Parse Error" "$export_log" "$export_console" >/dev/null; then
		tail -n 80 "$export_console" >&2
		echo "Export pack log contains engine errors. See $export_log" >&2
		return 1
	fi
	status=0
	# The pack excludes test/, so the check script stays on disk and reads res:// from the pack.
	timeout 60 "$GODOT_BIN" --headless --fixed-fps 60 --main-pack "$pack" --script "$ROOT/test/smoke/exported_pack_check.gd" --log-file "$log" </dev/null >"$console" 2>&1 || status=$?
	if [[ "$status" -ne 0 ]]; then
		tail -n 80 "$console" >&2
		echo "Godot exited $status for exported-pack. See $log" >&2
		return 1
	fi
	"$PYTHON_BIN" -B "$VALIDATOR" log --phase runtime --marker "EXPORT_PACK_OK enemies=7 starting=7 paths=6 spawned=1" "$log" "$console"
	echo "exported-pack: passed"
}

import_project
if [[ "$SUITE" == all || "$SUITE" == unit ]]; then
	run_gut unit -gdir=res://test/unit
fi
if [[ "$SUITE" == all || "$SUITE" == integration ]]; then
	run_gut integration -gdir=res://test/integration
fi
if [[ "$SUITE" == all || "$SUITE" == smoke ]]; then
	run_smoke touch-mode TOUCH_MODE_OK 60 -s res://test/touch_mode_check.gd -- --touch-controls
	run_smoke input-dispatch INPUT_DISPATCH_OK 60 -s res://test/smoke/input_dispatch_check.gd -- --touch-controls
	for arena in sun canyon crypt; do
		run_smoke "full-run-$arena" "FULL_RUN_OK $arena" 150 -s res://test/smoke/full_run_check.gd -- "--arena=$arena"
	done
	run_exported_pack_smoke
fi
echo "Requested test runs passed ($SUITE)."
