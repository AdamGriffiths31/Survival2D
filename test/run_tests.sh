#!/usr/bin/env bash
# Run the Desert Survival GUT suite.
# Unit and integration tests run headless. Touch tests need --touch-controls.
# Pause, key, and focus checks use injected input, which reaches the game under
# Godot 4.4 --headless.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT:-godot}"
LOG_DIR="${ROOT}/tmp/logs"
mkdir -p "$LOG_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
	echo "Godot 4.4 was not found. Set GODOT to the Godot 4.4 binary." >&2
	exit 1
fi

import_project() {
	"$GODOT_BIN" --headless --path "$ROOT" --import --log-file "$LOG_DIR/gut-import.log" >/dev/null
	if grep -E -q "SCRIPT ERROR|Parse Error" "$LOG_DIR/gut-import.log"; then
		echo "Script errors while importing the project. See $LOG_DIR/gut-import.log" >&2
		grep -E "SCRIPT ERROR|Parse Error" "$LOG_DIR/gut-import.log" >&2 || true
		exit 1
	fi
}

run_gut() {
	local name="$1"
	shift
	local log="$LOG_DIR/${name}.log"
	local status=0
	timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --log-file "$log" "$@" || status=$?
	if grep -E -q "SCRIPT ERROR|Parse Error" "$log"; then
		echo "Script errors in $log" >&2
		grep -E "SCRIPT ERROR|Parse Error" "$log" >&2 || true
		return 1
	fi
	local tests
	tests="$(grep -E '^Tests[[:space:]]+' "$log" | tail -n 1 | awk '{print $2}')"
	if [[ -z "${tests}" || "${tests}" == "0" ]]; then
		echo "No tests ran for $name. See $log" >&2
		return 1
	fi
	if grep -q "Nothing was run" "$log"; then
		echo "GUT reported that nothing ran for $name." >&2
		return 1
	fi
	if [[ "$status" -ne 0 ]]; then
		echo "Godot exited $status for $name. See $log" >&2
		return 1
	fi
	if grep -E -q '^[[:space:]]*Failing[[:space:]]+[1-9]' "$log"; then
		echo "Failing tests in $name. See $log" >&2
		return 1
	fi
	echo "$name: $tests tests"
}

import_project

run_gut gut-unit \
	-s res://addons/gut/gut_cmdln.gd \
	-gdir=res://test/unit \
	-ginclude_subdirs \
	-gexit \
	-gdisable_colors

run_gut gut-integration \
	-s res://addons/gut/gut_cmdln.gd \
	-gdir=res://test/integration \
	-ginclude_subdirs \
	-gexit \
	-gdisable_colors

touch_log="$LOG_DIR/touch-mode.log"
touch_status=0
timeout 60 "$GODOT_BIN" --headless --path "$ROOT" --log-file "$touch_log" \
	-s res://test/touch_mode_check.gd -- --touch-controls || touch_status=$?
if grep -E -q "SCRIPT ERROR|Parse Error" "$touch_log"; then
	echo "Script errors in $touch_log" >&2
	exit 1
fi
if [[ "$touch_status" -ne 0 ]] || ! grep -q "TOUCH_MODE_OK" "$touch_log"; then
	echo "Touch mode check failed. See $touch_log" >&2
	exit 1
fi
echo "touch-mode: enabled"

echo "All test runs passed."
