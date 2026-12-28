#!/usr/bin/env bash
# Pulls the Deck, then writes the facts of the play not yet reported to one file: logins, places, faults, speed, the
# captures and what each addon logged. It only counts. Reading them is .claude/skills/wow-addon-playtest/SKILL.md.
#   tools/deck-report.sh                                          pull, and report what is new
#   tools/deck-report.sh --no-pull --since "YYYY-MM-DD HH:MM:SS"  count again from then, with nothing marked as reported
# Prints the file's path, <pull folder>/reports/<time of the last line>.facts.md (then -2 and on, if two end in one second), or
# reports/recounts/ for a second count.
# With no report yet it takes the last day's play. If the pull fails it reads what is there and says so, in the file too.
# Exit 3 when the pull worked and nothing is new, 1 when it failed and nothing is new. JBT_DECK_PULLS names the folder, as
# for deck-pull.sh.
set -euo pipefail

usage() {
	echo 'usage: tools/deck-report.sh [--no-pull] [--since "YYYY-MM-DD HH:MM:SS"]' >&2
	exit 2
}
pull=yes since=-
while (($#)); do
	case $1 in
	--no-pull) pull=no ;;
	--since)
		since=${2:-}
		[[ $since =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}$ ]] || usage
		shift
		;;
	*) usage ;;
	esac
	shift
done

config=${JBT_DECK_CONFIG:-$HOME/.config/jig-boltgrip-toolkit/deck.env}
# shellcheck source=/dev/null
[[ -f $config ]] && . "$config"
pulls=${JBT_DECK_PULLS:-$HOME/.local/share/jig-boltgrip-toolkit/deck}
tools=$(cd "$(dirname "$0")" && pwd)

nothing=3
export JBT_PULLED="Not pulled: --no-pull."
if [[ $pull == yes ]]; then
	JBT_PULLED=$("$tools/deck-pull.sh" 2>&1) || {
		nothing=1
		JBT_PULLED="The pull failed, so newer play may be missing here:"$'\n'$JBT_PULLED
		echo "$JBT_PULLED" >&2
	}
fi

shopt -s nullglob
logs=("$pulls"/logs/*.log)
((${#logs[@]})) || {
	echo "No log in $pulls/logs. Play on the Deck, log out, then run this again." >&2
	exit 1
}
mkdir -p "$pulls/reports/recounts"
lua=$(command -v lua5.1 || command -v lua)
code=0
{
	for shot in "$pulls"/game/*/screenshots/*.* "$pulls"/game/Screenshots/*.*; do echo "capture $shot"; done
	grep -H 'blocked because of taint' "$pulls"/taint/*.log /dev/null || true
} | "$lua" "$tools/deck-report.lua" "$pulls" "$since" "${logs[@]}" || code=$?
((code != 3)) || {
	echo "No play that is not in a report already." >&2
	exit "$nothing"
}
exit "$code"
