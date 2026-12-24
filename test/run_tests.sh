#!/usr/bin/env bash
# Run the Desert Survival GUT suite.
# Unit and integration tests run headless at a fixed 60 FPS.
# The touch-mode smoke test runs separately with --touch-controls.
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
	local log="$LOG_DIR/gut-import.log"
	local errors='SCRIPT ERROR|Parse Error'
	local cold_theme_error='^ERROR: res://resources/theme/theme\.tres:[0-9]+ - Parse Error: \[ext_resource\] referenced non-existent resource at: res://(assets/ui/ui\.png|resources/theme/Rockboxcond12\.ttf)\.'
	timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --import --log-file "$log" >/dev/null
	# Godot 4.4 loads the custom theme before importing its textures/fonts
	# on a clean checkout. Retry only this known bootstrap error; never
	# suppress unrelated script or resource parse errors.
	if grep -E -q "$errors" "$log"; then
		if grep -E "$errors" "$log" | grep -Ev "$cold_theme_error"; then
			echo "Unexpected import errors. See $log" >&2
			exit 1
		fi
		log="$LOG_DIR/gut-import-retry.log"
		timeout 120 "$GODOT_BIN" --headless --path "$ROOT" --import --log-file "$log" >/dev/null
		if grep -E -q "$errors" "$log"; then
			echo "Script errors after re-import. See $log" >&2
			grep -E "$errors" "$log" >&2
			exit 1
		fi
	fi
}

run_gut() {
	local name="$1"
	shift
	local log="$LOG_DIR/${name}.log"
	local status=0
	timeout 120 "$GODOT_BIN" --headless --fixed-fps 60 --path "$ROOT" --log-file "$log" "$@" || status=$?
	if grep -E -q "SCRIPT ERROR|Parse Error" "$log"; then
		echo "Script errors in $log" >&2
		grep -E "SCRIPT ERROR|Parse Error" "$log" >&2 || true
		return 1
	fi
	local passing assertions
	passing="$(awk '/^[[:space:]]*Passing[[:space:]]+/ { count=$2 } END { print count }' "$log")"
	assertions="$(awk '/^Asserts[[:space:]]+/ { count=$2 } END { print count }' "$log")"
	if [[ ! "$passing" =~ ^[1-9][0-9]*$ || ! "$assertions" =~ ^[1-9][0-9]*$ ]]; then
		echo "No passing tests with assertions for $name. See $log" >&2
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
	echo "$name: $passing passing tests, $assertions assertions"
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
