#!/bin/bash
# Runs every check in tests/, four at a time, and prints one line for each.
# Usage: tools/run_checks.sh [name ...]
cd "$(dirname "$0")/.." || exit 1
export LOGS=$(mktemp -d)
one() {
	extra=
	case $1 in
		quickstep_performance) extra="--fixed-fps 60 --frame-delay 1" ;;
		traffic|crash|streets|playthrough|bridges|hills|paving|steering|handling) extra="--fixed-fps 60" ;;
	esac
	timeout 150 godot --headless --path . $extra --script "tests/$1.gd" >"$LOGS/$1.log" 2>&1
	code=$?
	if [ $code != 0 ] || grep -qE "SCRIPT ERROR|^ERROR: (Condition|Index|Invalid|Parameter|Can.t|Failed)" "$LOGS/$1.log"; then
		echo "FAIL $1 (exit $code)"
		grep -vE "^ |^$|Godot Engine" "$LOGS/$1.log" | cut -c1-220 | head -8
		return 1
	fi
	echo "ok   $1"
}
export -f one
if [ $# = 0 ]; then
	set -- $(ls tests/*.gd | xargs -n1 basename -s .gd)
fi
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'one {}'
code=$?
rm -r "$LOGS"
exit $code
