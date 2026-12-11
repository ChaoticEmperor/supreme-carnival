# Shared helper for the scripts in tools/. Do not run it: other scripts load it with
#   . "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"
#
# It sets:
#   REPO_ROOT  the top folder of this repository (worked out from this file's place,
#              so the tools work from any current folder)
#   GAME_DIR   the Godot project folder (REPO_ROOT/game)
#   GODOT      the Godot program to run
#
# Godot is looked for in this order:
#   1. the GODOT_BIN environment variable (a full path, or a command name)
#   2. a program called "godot" on the PATH
#
# On Windows (Git Bash) point GODOT_BIN at the "console" .exe, for example
#   export GODOT_BIN="/c/Tools/Godot_v4.8-stable_win64_console.exe"
# because only that one prints its output to the terminal.

GODOT_WANTED_VERSION="4.8"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME_DIR="$REPO_ROOT/game"

godot_env_fail() {
	printf '\nPROBLEM: %s\n' "$1" >&2
	shift
	while [ "$#" -gt 0 ]; do
		printf '  %s\n' "$1" >&2
		shift
	done
	printf '\n' >&2
}

godot_env_resolve() {
	local found=""
	if [ -n "${GODOT_BIN:-}" ]; then
		if [ -f "$GODOT_BIN" ]; then
			found="$GODOT_BIN"
		elif found="$(command -v "$GODOT_BIN" 2>/dev/null)" && [ -n "$found" ]; then
			:
		else
			godot_env_fail "GODOT_BIN is set, but there is no Godot program there." \
				"GODOT_BIN = $GODOT_BIN" \
				"Fix the path, or unset GODOT_BIN to use \"godot\" from the PATH."
			return 1
		fi
	elif found="$(command -v godot 2>/dev/null)" && [ -n "$found" ]; then
		:
	else
		godot_env_fail "Godot was not found on this computer." \
			"Install Godot $GODOT_WANTED_VERSION (Standard build) from https://godotengine.org/download/archive/" \
			"Then either add it to the PATH under the name \"godot\"," \
			"or set GODOT_BIN to the full path of the Godot program, for example:" \
			"  export GODOT_BIN=\"/path/to/Godot_v$GODOT_WANTED_VERSION-stable_linux.x86_64\""
		return 1
	fi

	local version=""
	if ! version="$("$found" --version 2>/dev/null | head -n 1 | tr -d '\r')" || [ -z "$version" ]; then
		godot_env_fail "The Godot program could not be started." \
			"Tried: $found --version" \
			"Check that the file is a Godot editor and that you are allowed to run it." \
			"On Windows, use the file whose name ends in _console.exe."
		return 1
	fi

	case "$version" in
		[0-9]*.[0-9]*) ;;
		*)
			godot_env_fail "The program that was found is not Godot." \
				"Tried: $found --version" \
				"It answered: $version" \
				"Set GODOT_BIN to the full path of the Godot $GODOT_WANTED_VERSION program."
			return 1
			;;
	esac

	GODOT="$found"
	GODOT_VERSION="$version"
	case "$version" in
		"$GODOT_WANTED_VERSION".stable.*) ;;
		*)
			printf 'WARNING: this project is locked to Godot %s, but %s is version %s.\n' \
				"$GODOT_WANTED_VERSION" "$found" "$version" >&2
			printf '         Things may break. See docs/VERSIONS.md.\n' >&2
			;;
	esac
	return 0
}

if [ ! -f "$GAME_DIR/project.godot" ]; then
	godot_env_fail "The Godot project is missing." \
		"Expected to find: $GAME_DIR/project.godot"
	return 1 2>/dev/null || exit 1
fi

godot_env_resolve || { return 1 2>/dev/null || exit 1; }

export REPO_ROOT GAME_DIR GODOT GODOT_VERSION
