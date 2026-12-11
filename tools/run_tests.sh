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
#   STEP_TIMEOUT    seconds before a stuck step is stopped (default 300). This needs
#                   the "timeout" command, which macOS does not have; without it a
#                   stuck step has to be stopped by hand with Ctrl+C.

set -euo pipefail

case "${1:-}" in
	'') ;;
	-h | --help | help)
		sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
		exit 0
		;;
	*)
		echo "This script takes no arguments. Run it with --help to read what it does." >&2
		exit 2
		;;
esac

. "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"

LAUNCH_FRAMES="${LAUNCH_FRAMES:-60}"
STEP_TIMEOUT="${STEP_TIMEOUT:-300}"
case "$LAUNCH_FRAMES$STEP_TIMEOUT" in
	*[!0-9]*)
		echo "LAUNCH_FRAMES and STEP_TIMEOUT must be whole numbers, for example 60 and 300." >&2
		exit 2
		;;
esac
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

# Lists the files Godot could not import. Godot prints the error only the first time
# it tries; after that the only trace is "valid=false" in the .import file next to
# the asset, so that is what this looks for.
bad_imports() {
	(cd "$GAME_DIR" && find . -name '.godot' -prune -o -type f -name '*.import' \
		-exec grep -l '^valid=false' {} + 2>/dev/null || true) \
		| sed -e 's|^\./||' -e 's|\.import$||'
}

# Reads one number from GUT's summary, for example "Passing Tests   21".
summary_number() {
	local n
	n="$(sed -n -E "s/^$1[[:space:]]+([0-9]+).*$/\1/p" "$TESTS_LOG" | tail -n 1)"
	printf '%s' "${n:-0}"
}

mkdir -p "$LOG_DIR"
printf 'Automatic checks for the game (Godot %s)\n' "$GODOT_VERSION"
if ! command -v timeout >/dev/null 2>&1; then
	printf 'NOTE: this computer has no "timeout" command, so a step that hangs is not stopped\n'
	printf '      after %ss. If a step seems stuck, press Ctrl+C.\n' "$STEP_TIMEOUT"
fi
printf '\n'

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
elif [ -n "$(bad_imports)" ]; then
	fail "Godot could not import these files (it prints the reason only the first time it tries):"
	bad_imports | sed 's|^|game/|' | show_lines
	printf '    %s\n' "Fix or replace each file. To see Godot's reason again, delete the file" \
		"with the same name plus .import next to it and run this again."
else
	ok
fi

# ----------------------------------------------------------------- 2. tests
step "[2/3] Running the tests (GUT)"
test_files="$(find "$GAME_DIR/tests" -type f -name 'test_*.gd' | wc -l | tr -d '[:space:]')"
code=0
run_godot "$TESTS_LOG" --headless --path "$GAME_DIR" \
	-s res://addons/gut/gut_cmdln.gd -gexit || code=$?
# A file that holds tests but is not called test_*.gd is never run by GUT.
misnamed="$({ cd "$REPO_ROOT" && grep -r -l -E '^func[[:space:]]+test_' --include='*.gd' game/tests || true; } \
	| { grep -v -E '/test_[^/]*\.gd$' || true; })"
scripts_run="$(summary_number 'Scripts')"
tests_run="$(summary_number 'Tests')"
tests_passed="$(summary_number 'Passing Tests')"
tests_failed="$(summary_number 'Failing Tests')"
tests_summary="$tests_run tests, $tests_passed passed, $tests_failed failed"
# GUT fails a test that prints an error, unless the test said it expected one. It
# does not notice errors printed outside a test (before_all, before_each, after_all,
# or while the game's own scripts start), so those are counted here.
errors_printed="$(count_matches '^ERROR:|^SCRIPT ERROR:' "$TESTS_LOG")"
errors_expected="$(count_matches '^\[ExpectedError\]' "$TESTS_LOG")"
# Prints the part of GUT's summary that names the tests and says what is wrong.
show_summary() {
	sed -n '/^= Run Summary/,/^Totals/p' "$TESTS_LOG" \
		| { grep -v -E '^(=|Totals|-+$|$)' || true; } | show_lines
}
if [ "$code" -ne 0 ] && grep -q '^= Run Summary' "$TESTS_LOG"; then
	if [ "$tests_failed" -ne 0 ]; then
		fail "$tests_summary. Full log: $TESTS_LOG"
	else
		fail "GUT reported a problem outside the tests themselves ($tests_summary)." \
			"Full log: $TESTS_LOG"
	fi
	show_summary
elif [ "$code" -ne 0 ]; then
	fail "The test run stopped with exit code $code (124 means it took longer than ${STEP_TIMEOUT}s)." \
		"Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG"
elif [ "$(count_matches "$LOAD_ERROR_PATTERN" "$TESTS_LOG")" -ne 0 ]; then
	fail "A script did not load during the tests ($tests_summary)." \
		"GUT skips a test file that does not load, so this counts as a failure." \
		"Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG" "$LOAD_ERROR_PATTERN"
elif [ "$tests_run" -eq 0 ]; then
	fail "No tests ran. Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG"
elif [ -n "$misnamed" ]; then
	fail "A file with tests is never run, because its name does not start with test_:"
	printf '%s\n' "$misnamed" | show_lines
elif [ "$scripts_run" -lt "$test_files" ]; then
	fail "game/tests has $test_files test files but GUT ran only $scripts_run." \
		"A test file was skipped. Full log: $TESTS_LOG"
	{ grep -E 'GUT (WARNING|ERROR)' "$TESTS_LOG" || true; } | show_lines
elif [ "$tests_passed" -ne "$tests_run" ]; then
	fail "$tests_summary; a test is marked as not finished (pending) or checks nothing." \
		"Full log: $TESTS_LOG"
	show_summary
elif ! grep -q 'All tests passed' "$TESTS_LOG"; then
	fail "GUT did not report success ($tests_summary). Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG"
elif [ "$errors_printed" -gt "$errors_expected" ]; then
	fail "All $tests_run tests passed, but Godot printed errors outside a test" \
		"(for example in before_all, before_each or after_all). Full log: $TESTS_LOG"
	show_errors "$TESTS_LOG"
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
