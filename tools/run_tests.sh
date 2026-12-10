#!/usr/bin/env bash
# Runs every automatic check for the Godot project. Works from any folder:
#
#   tools/run_tests.sh
#
# It does three things, in order:
#   1. imports the project (so a fresh clone works with no manual steps)
#   2. runs all GUT tests in game/tests
#   3. starts the main scene for a moment and looks for script errors
#
# It ends with exit code 0 only when all three passed. Anything else is a failure.
# Full Godot output is kept in build/test_logs/ (that folder is not in Git).
#
# Optional settings (environment variables):
#   GODOT_BIN       path to the Godot program (see tools/godot_env.sh)
#   LAUNCH_FRAMES   how many frames step 3 runs for (default 60)
#   STEP_TIMEOUT    seconds before a stuck step is stopped (default 300)

set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"

LAUNCH_FRAMES="${LAUNCH_FRAMES:-60}"
STEP_TIMEOUT="${STEP_TIMEOUT:-300}"
LOG_DIR="$REPO_ROOT/build/test_logs"
IMPORT_LOG="$LOG_DIR/1_import.log"
TESTS_LOG="$LOG_DIR/2_tests.log"
LAUNCH_LOG="$LOG_DIR/3_launch.log"

# Lines in Godot's output that mean something is broken. Godot itself still
# exits with code 0 after most of these, so the logs have to be read.
ERROR_PATTERN='SCRIPT ERROR|^ERROR:|Parse Error|Compile Error|Failed to load script'
# During the tests GUT already fails a test that causes an error. What GUT does
# not catch is a script that will not load: it skips that file and carries on.
LOAD_ERROR_PATTERN='Parse Error|Compile Error|Failed to load script|GUT ERROR'
MAX_LINES_SHOWN=16
ESC="$(printf '\033')"
CR="$(printf '\r')"
FAILED=0

# run_godot LOGFILE ARGS...  Runs Godot, saves its output without colour codes.
run_godot() {
	local log="$1"
	shift
	local code=0
	if command -v timeout >/dev/null 2>&1; then
		timeout "$STEP_TIMEOUT" "$GODOT" "$@" >"$log.raw" 2>&1 || code=$?
	else
		"$GODOT" "$@" >"$log.raw" 2>&1 || code=$?
	fi
	sed -e "s/${ESC}\[[0-9;]*m//g" -e "s/${CR}\$//" "$log.raw" >"$log"
	rm -f "$log.raw"
	return "$code"
}

step() { printf '%-44s' "$1"; }
ok() { printf 'OK   %s\n' "${1:-}"; }
fail() {
	FAILED=1
	printf 'FAILED\n'
	printf '    %s\n' "$@"
}

# Prints the first few lines it is given, indented, and says if there were more.
show_lines() {
	awk -v max="$MAX_LINES_SHOWN" '
		NR <= max { print "    | " $0 }
		END { if (NR > max) print "    | ... (" NR - max " more lines in the log)" }'
}

# show_errors LOGFILE [PATTERN]  Prints the error lines of a log, with where they happened.
show_errors() {
	{ grep -E -A 1 "${2:-$ERROR_PATTERN}" "$1" || true; } | { grep -v '^--$' || true; } | show_lines
}

count_matches() {
	local n
	n="$(grep -E -c "$1" "$2" || true)"
	printf '%s' "${n:-0}"
}

# Reads one number from GUT's summary, for example "Passing Tests   21".
summary_number() {
	local n
	n="$(sed -n -E "s/^$1[[:space:]]+([0-9]+).*$/\1/p" "$TESTS_LOG" | tail -n 1)"
	printf '%s' "${n:-0}"
}

mkdir -p "$LOG_DIR"
printf 'Automatic checks for the game (Godot %s)\n\n' "$GODOT_VERSION"

# ---------------------------------------------------------------- 1. import
step "[1/3] Importing the project"
code=0
run_godot "$IMPORT_LOG" --headless --path "$GAME_DIR" --import || code=$?
if [ "$code" -ne 0 ]; then
	fail "Godot stopped with exit code $code (124 means it took longer than ${STEP_TIMEOUT}s)." \
		"Full log: $IMPORT_LOG"
	show_errors "$IMPORT_LOG"
elif [ "$(count_matches "$ERROR_PATTERN" "$IMPORT_LOG")" -ne 0 ]; then
	fail "Godot reported errors while importing. Full log: $IMPORT_LOG"
	show_errors "$IMPORT_LOG"
else
	ok
fi

# ----------------------------------------------------------------- 2. tests
step "[2/3] Running the tests (GUT)"
test_files="$(find "$GAME_DIR/tests" -type f -name 'test_*.gd' | wc -l | tr -d '[:space:]')"
code=0
run_godot "$TESTS_LOG" --headless --path "$GAME_DIR" \
	-s res://addons/gut/gut_cmdln.gd -gexit || code=$?
scripts_run="$(summary_number 'Scripts')"
tests_run="$(summary_number 'Tests')"
tests_passed="$(summary_number 'Passing Tests')"
tests_failed="$(summary_number 'Failing Tests')"
tests_summary="$tests_run tests, $tests_passed passed, $tests_failed failed"
if [ "$code" -ne 0 ] && [ "$tests_failed" -ne 0 ]; then
	fail "$tests_summary. Full log: $TESTS_LOG"
	sed -n '/^= Run Summary/,/^Totals/p' "$TESTS_LOG" \
		| { grep -v -E '^(=|Totals|-+$|$)' || true; } | show_lines
elif [ "$code" -ne 0 ]; then
	fail "The test run stopped with exit code $code (124 means it took longer than ${STEP_TIMEOUT}s)." \
		"Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG"
elif [ "$(count_matches "$LOAD_ERROR_PATTERN" "$TESTS_LOG")" -ne 0 ]; then
	fail "A script did not load during the tests ($tests_summary)." \
		"GUT skips a test file that does not load, so this counts as a failure." \
		"Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG" "$LOAD_ERROR_PATTERN"
elif [ "$tests_run" -eq 0 ] || ! grep -q 'All tests passed' "$TESTS_LOG"; then
	fail "No tests ran, or GUT did not report success. Full log: $TESTS_LOG"
elif [ "$scripts_run" -lt "$test_files" ]; then
	fail "game/tests has $test_files test files but GUT ran only $scripts_run." \
		"A test file was skipped. Full log: $TESTS_LOG"
	{ grep -E 'GUT (WARNING|ERROR)' "$TESTS_LOG" || true; } | show_lines
elif [ "$tests_passed" -ne "$tests_run" ]; then
	fail "$tests_summary; some tests were skipped or are unfinished. Full log: $TESTS_LOG"
else
	ok "($tests_run tests in $scripts_run files, all passed)"
fi

# ---------------------------------------------------------------- 3. launch
step "[3/3] Starting the game ($LAUNCH_FRAMES frames)"
code=0
run_godot "$LAUNCH_LOG" --headless --path "$GAME_DIR" --quit-after "$LAUNCH_FRAMES" || code=$?
if [ "$code" -ne 0 ]; then
	fail "The game stopped with exit code $code (124 means it took longer than ${STEP_TIMEOUT}s)." \
		"Full log: $LAUNCH_LOG"
	show_errors "$LAUNCH_LOG"
elif [ "$(count_matches "$ERROR_PATTERN" "$LAUNCH_LOG")" -ne 0 ]; then
	fail "The game printed errors when it started. Full log: $LAUNCH_LOG"
	show_errors "$LAUNCH_LOG"
else
	ok
fi

# ------------------------------------------------------------------ result
warnings="$(cat "$IMPORT_LOG" "$TESTS_LOG" "$LAUNCH_LOG" | grep -E -c '^WARNING:|GUT WARNING' || true)"
printf '\n'
if [ "$FAILED" -ne 0 ]; then
	printf 'RESULT: FAILED. Fix the problems above, then run this again.\n'
	exit 1
fi
if [ "${warnings:-0}" -ne 0 ]; then
	printf 'Note: Godot printed %s warning(s). They do not fail the run; see %s\n' "$warnings" "$LOG_DIR"
fi
printf 'RESULT: ALL CHECKS PASSED\n'
