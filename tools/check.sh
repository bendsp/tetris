#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

mkdir -p logs

echo "Godot version:"
godot --version

echo
echo "Importing assets..."
import_output="$(godot --headless --path . --import --quit 2>&1)"
echo "$import_output"

if grep -Eq "(SCRIPT ERROR|ERROR:|Debugger Break)" <<<"$import_output"; then
	echo
	echo "FAILED: Godot reported an error while importing assets."
	exit 1
fi

echo
echo "Checking project load and main scene..."
check_output="$(
	godot \
		--headless \
		--path . \
		--debug \
		--log-file logs/check.log \
		--quit-after 2 2>&1
)"

echo "$check_output"

if grep -Eq "(SCRIPT ERROR|ERROR:|Debugger Break)" <<<"$check_output"; then
	echo
	echo "FAILED: Godot reported an error while loading the project."
	echo "Log: logs/check.log"
	exit 1
fi

echo
echo "OK: project loaded without script or scene errors."
echo "Log: logs/check.log"
