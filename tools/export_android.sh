#!/usr/bin/env bash
# Builds the Android version of the game. Works from any folder.
#
#   tools/export_android.sh debug     makes build/game-debug.apk  (install on the test phone)
#   tools/export_android.sh release   makes build/game.aab        (app bundle for Google Play)
#   tools/export_android.sh check     only checks that everything needed is installed
#
# Before building it checks for Godot, Godot's export templates, Java and the
# Android SDK, and says in plain words what is missing.
#
# A release build is refused while the package name in game/export_presets.cfg is
# still the placeholder com.example.untitledzombiegame: Google Play fixes the
# package name for ever at the first upload. A debug build only notes it.
#
# Signing the release build: the upload keystore is never stored in this
# repository. Godot reads it from three environment variables, which you set in
# your own terminal just before a release build (get them from your password
# manager; do not write them into any file here):
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH      full path of the keystore file
#   GODOT_ANDROID_KEYSTORE_RELEASE_USER      the key alias inside the keystore
#   GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD  the keystore password
# The debug build uses Godot's own debug keystore, which Godot makes by itself.
#
# Optional settings (environment variables):
#   GODOT_BIN            path to the Godot program (see tools/godot_env.sh)
#   EXPORT_SKIP_CHECKS=1 skip the checks and let Godot report problems itself
#                        (for unusual setups, such as a "self-contained" Godot)

set -euo pipefail

# Prints the explanation at the top of this file.
usage() {
	sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

MODE="${1:-}"
case "$MODE" in
	debug)
		PRESET="Android APK"
		EXPORT_FLAG="--export-debug"
		OUTPUT_NAME="game-debug.apk"
		;;
	release)
		PRESET="Android"
		EXPORT_FLAG="--export-release"
		OUTPUT_NAME="game.aab"
		;;
	check) ;;
	-h | --help | help)
		usage
		exit 0
		;;
	*)
		usage >&2
		exit 2
		;;
esac

. "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"

WANTED_JAVA=17
WANTED_PLATFORM="android-36"
WANTED_BUILD_TOOLS="36.1.0"
PROBLEMS=0

good() { printf '  OK       %s\n' "$1"; }
note() { printf '  NOTE     %s\n' "$1"; }
missing() {
	PROBLEMS=$((PROBLEMS + 1))
	printf '  MISSING  %s\n' "$1"
	shift
	printf '             %s\n' "$@"
}

# Where Godot keeps its own files on this kind of computer.
godot_folders() {
	local appdata
	case "$(uname -s)" in
		Darwin)
			GODOT_DATA_DIR="$HOME/Library/Application Support/Godot"
			GODOT_CONFIG_DIR="$GODOT_DATA_DIR"
			;;
		MINGW* | MSYS* | CYGWIN*)
			appdata="${APPDATA:-}"
			if command -v cygpath >/dev/null 2>&1 && [ -n "$appdata" ]; then
				appdata="$(cygpath -u "$appdata" || printf '%s' "$appdata")"
			fi
			GODOT_DATA_DIR="$appdata/Godot"
			GODOT_CONFIG_DIR="$GODOT_DATA_DIR"
			;;
		*)
			GODOT_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot"
			GODOT_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
			;;
	esac
}

# Prints the value Godot has saved for one of its Editor Settings (or nothing).
saved_editor_setting() {
	{ sed -n "s|^$1 = \"\(.*\)\"[[:space:]]*\$|\1|p" "$EDITOR_SETTINGS_FILE" || true; } \
		| head -n 1 | tr -d '\r'
}

# check_preset NAME  The preset names here must match game/export_presets.cfg.
check_preset() {
	if grep -q "^name=\"$1\"\$" "$GAME_DIR/export_presets.cfg" 2>/dev/null; then
		good "Export preset \"$1\" (game/export_presets.cfg)"
	else
		missing "Export preset \"$1\"" \
			"game/export_presets.cfg has no preset with that exact name." \
			"Restore the file from Git: git checkout -- game/export_presets.cfg"
	fi
}

check_templates() {
	local folder="$GODOT_DATA_DIR/export_templates/$TEMPLATE_VERSION"
	if [ -f "$folder/android_source.zip" ]; then
		good "Godot export templates $TEMPLATE_VERSION"
	else
		missing "Godot export templates $TEMPLATE_VERSION" \
			"These are the ready-made Android parts that Godot builds the game from." \
			"Open Godot, then: Editor > Manage Export Templates > Download and Install." \
			"Looked for: $folder/android_source.zip"
	fi
}

check_java() {
	local java_home="$1" from="$2" version major
	local java_program=""
	if [ -n "$java_home" ] && [ -f "$java_home/bin/java" ]; then
		java_program="$java_home/bin/java"
	elif [ -n "$java_home" ] && [ -f "$java_home/bin/java.exe" ]; then
		java_program="$java_home/bin/java.exe"
	fi
	if [ -z "$java_program" ]; then
		missing "Java (OpenJDK $WANTED_JAVA or newer)" \
			"Godot needs a Java kit to build Android apps. Java folder from $from: ${java_home:-(empty)}" \
			"Install OpenJDK $WANTED_JAVA, then open Godot and set:" \
			"  Editor > Editor Settings > Export > Android > Java SDK Path" \
			"(Godot only reads the JAVA_HOME variable the first time it ever runs on a computer.)"
		return
	fi
	version="$({ "$java_program" -version 2>&1 || true; } \
		| sed -n 's/.* version "\([^"]*\)".*/\1/p' | head -n 1)"
	major="${version%%.*}"
	case "$major" in
		'' | *[!0-9]*)
			note "Java found at $java_home, but its version could not be read."
			;;
		*)
			if [ "$major" -lt "$WANTED_JAVA" ]; then
				missing "Java (OpenJDK $WANTED_JAVA or newer)" \
					"Found Java $version at $java_home, which is too old." \
					"Install OpenJDK $WANTED_JAVA and set it in Godot:" \
					"  Editor > Editor Settings > Export > Android > Java SDK Path"
			elif [ "$major" -ne "$WANTED_JAVA" ]; then
				good "Java $version ($java_home)"
				note "The plan names OpenJDK $WANTED_JAVA or newer. If the build fails with Java $major, try $WANTED_JAVA."
			else
				good "Java $version ($java_home)"
			fi
			;;
	esac
}

check_sdk() {
	local sdk="$1" from="$2" lacking=""
	if [ -z "$sdk" ] || [ ! -d "$sdk" ]; then
		lacking="the folder itself"
	else
		if [ ! -f "$sdk/platform-tools/adb" ] && [ ! -f "$sdk/platform-tools/adb.exe" ]; then
			lacking="platform-tools"
		fi
		# Godot 4.8 refuses to build unless these exact parts are in the SDK.
		if [ ! -d "$sdk/build-tools/$WANTED_BUILD_TOOLS" ]; then
			lacking="${lacking:+$lacking, }build-tools $WANTED_BUILD_TOOLS"
		fi
		if [ ! -d "$sdk/platforms/$WANTED_PLATFORM" ]; then
			lacking="${lacking:+$lacking, }Platform 36 (platforms/$WANTED_PLATFORM)"
		fi
		if [ ! -d "$sdk/cmdline-tools/latest" ]; then
			lacking="${lacking:+$lacking, }command-line tools (cmdline-tools/latest)"
		fi
	fi
	if [ -n "$lacking" ]; then
		missing "Android SDK" \
			"Android SDK folder from $from: ${sdk:-(empty)}" \
			"Not found there: $lacking" \
			"Install the Android SDK (Android Studio, or the command-line tools) with" \
			"platform-tools, build-tools $WANTED_BUILD_TOOLS, Platform 36 and the command-line tools (latest)." \
			"Then open Godot and set:" \
			"  Editor > Editor Settings > Export > Android > Android SDK Path" \
			"(Godot only reads the ANDROID_HOME variable the first time it ever runs on a computer.)"
		return
	fi
	good "Android SDK ($sdk)"
	if [ ! -d "$sdk/licenses" ]; then
		note "The Android SDK licences are not accepted yet (the SDK has no licenses folder)."
		note "Accept them once, yourself, with the SDK manager:  sdkmanager --licenses"
	fi
}

# The package name is the app's permanent identity on Google Play.
check_package_name() {
	local preset="$1" name
	name="$(awk -v want="name=\"$preset\"" '
		{ sub(/\r$/, "") }
		/^name=/ { inside = ($0 == want) }
		inside && /^package\/unique_name=/ { gsub(/^[^"]*"|"[[:space:]]*$/, ""); print; exit }' \
		"$GAME_DIR/export_presets.cfg" 2>/dev/null | tr -d '\r')"
	# Google Play refuses every package name that starts with com.example.
	case "$name" in
		''|com.example|com.example.*) ;;
		*) return 0 ;;
	esac
	if [ "$MODE" = "release" ]; then
		missing "Package name" \
			"The package name is still a com.example placeholder (${name:-empty})." \
			"Google Play fixes the package name for ever at the first upload, so choose the" \
			"real one first (see 'App package name' in docs/PLAN.md) and put it into both presets in" \
			"game/export_presets.cfg (the two lines that start with package/unique_name)."
	else
		note "The package name of preset \"$preset\" is still a com.example placeholder (${name:-empty})."
		note "That is fine for the test phone. A release build is refused until it is changed."
	fi
}

check_release_signing() {
	local name unset_names=""
	for name in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER \
		GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; do
		if [ -z "${!name:-}" ]; then
			unset_names="${unset_names:+$unset_names, }$name"
		fi
	done
	if [ -n "$unset_names" ]; then
		missing "Release signing" \
			"Not set in this terminal: $unset_names" \
			"A release build must be signed with your upload keystore. Set the three" \
			"GODOT_ANDROID_KEYSTORE_RELEASE_... variables (see the top of this script)."
	elif [ ! -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]; then
		missing "Release signing" \
			"GODOT_ANDROID_KEYSTORE_RELEASE_PATH does not point to a file that exists."
	else
		good "Release signing (keystore file found; alias and password are set)"
	fi
}

run_checks() {
	local java_home sdk java_from sdk_from
	godot_folders
	TEMPLATE_VERSION="${GODOT_VERSION%.*.*}"
	EDITOR_SETTINGS_FILE="$GODOT_CONFIG_DIR/editor_settings-$(printf '%s' "$GODOT_VERSION" | cut -d. -f1,2).tres"

	printf 'Checking what the Android build needs:\n'
	good "Godot $GODOT_VERSION"
	if [ "$MODE" = "check" ]; then
		check_preset "Android APK"
		check_preset "Android"
	else
		check_preset "$PRESET"
	fi
	check_templates
	if [ -f "$EDITOR_SETTINGS_FILE" ]; then
		# Godot has run here before: it now uses only what its Editor Settings say.
		java_from="Godot's Editor Settings"
		sdk_from="Godot's Editor Settings"
		java_home="$(saved_editor_setting 'export/android/java_sdk_path')"
		sdk="$(saved_editor_setting 'export/android/android_sdk_path')"
	else
		# First run on this computer: Godot will copy these variables into its settings.
		if [ -n "${JAVA_HOME:-}" ]; then
			java_from="the JAVA_HOME variable"
			java_home="$JAVA_HOME"
		else
			java_from="Godot's own folder (JAVA_HOME is not set)"
			java_home="$GODOT_DATA_DIR/java-sdk-$WANTED_JAVA"
		fi
		if [ -n "${ANDROID_HOME:-}" ]; then
			sdk_from="the ANDROID_HOME variable"
			sdk="$ANDROID_HOME"
		else
			# Godot 4.8 no longer looks in Android Studio's folder. Its own default is a
			# folder inside Godot's data folder, the same on every kind of computer.
			sdk_from="Godot's own folder (ANDROID_HOME is not set)"
			sdk="$GODOT_DATA_DIR/android-sdk"
		fi
	fi
	check_java "$java_home" "$java_from"
	check_sdk "$sdk" "$sdk_from"
	if [ "$MODE" = "check" ]; then
		check_package_name "Android APK"
	else
		check_package_name "$PRESET"
	fi
	if [ "$MODE" = "release" ]; then
		check_release_signing
	fi
}

# Hides secret values in anything Godot or Gradle prints.
hide_secrets() {
	local line secret
	while IFS= read -r line || [ -n "$line" ]; do
		for secret in "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" \
			"${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:-}"; do
			if [ -n "$secret" ]; then
				line="${line//"$secret"/[hidden]}"
			fi
		done
		printf '%s\n' "$line"
	done
}

if [ "${EXPORT_SKIP_CHECKS:-0}" = "1" ] && [ "$MODE" != "check" ]; then
	printf 'Checks skipped (EXPORT_SKIP_CHECKS=1).\n'
	check_package_name "$PRESET"   # the one check that is never skipped for a release build
	if [ "$PROBLEMS" -ne 0 ]; then
		printf '\nNothing was built.\n'
		exit 1
	fi
else
	run_checks
	if [ "$PROBLEMS" -ne 0 ]; then
		printf '\n%s thing(s) missing. Nothing was built.\n' "$PROBLEMS"
		exit 1
	fi
	printf 'Everything needed is in place.\n'
fi
if [ "$MODE" = "check" ]; then
	exit 0
fi

OUTPUT="$REPO_ROOT/build/$OUTPUT_NAME"
LOG="$REPO_ROOT/build/export_android_$MODE.log"
ESC="$(printf '\033')"
CR="$(printf '\r')"
mkdir -p "$REPO_ROOT/build"
rm -f "$OUTPUT"

printf '\nBuilding %s with preset "%s".\n' "$OUTPUT_NAME" "$PRESET"
printf 'The first build downloads Android build tools and can take many minutes.\n\n'

code=0
"$GODOT" --headless --path "$GAME_DIR" --install-android-build-template \
	"$EXPORT_FLAG" "$PRESET" "$OUTPUT" 2>&1 \
	| sed -e "s/${ESC}\[[0-9;]*m//g" -e "s/${CR}\$//" | hide_secrets >"$LOG" || code=$?

if [ "$code" -ne 0 ] || [ ! -s "$OUTPUT" ]; then
	printf 'BUILD FAILED (Godot exit code %s). The last lines Godot printed:\n\n' "$code"
	grep -v -E '^\[ *[0-9]+% \]|^$' "$LOG" | tail -n 25 | sed 's/^/  | /' || true
	printf '\nFull log: %s\n' "$LOG"
	exit 1
fi

printf 'BUILD OK: %s (%s bytes)\n' "$OUTPUT" "$(wc -c <"$OUTPUT" | tr -d '[:space:]')"
if [ "$MODE" = "debug" ]; then
	printf 'To put it on the phone (USB debugging on):  adb install -r "%s"\n' "$OUTPUT"
else
	printf 'Upload this file to Google Play Console. Keep the keystore and its password safe.\n'
fi
