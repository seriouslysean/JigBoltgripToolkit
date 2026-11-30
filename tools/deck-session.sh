#!/usr/bin/env bash
# Reads one module's latest working-build session back from the Steam Deck, so a profiling run is read the same way every
# time (.claude/skills/module-profile/SKILL.md). It copies the module's saved-variables file into a fresh temporary
# folder, finds the last session whose header names the commit, and prints what a run is read from: the header, the
# events counted by name, every fault with its stack, the slow frames and peak rises, the timings by largest, the CPU and
# memory lines and the tier counts. Character names are masked. It only reads from the Deck.
#   tools/deck-session.sh <module-folder-name> [commit-prefix]
# The Deck is named outside the repository: JBT_DECK_HOST and JBT_DECK_SAVED, from the environment or from the file
# JBT_DECK_CONFIG names (default ~/.config/jig-boltgrip-toolkit/deck.env).
set -euo pipefail

TIMING_LINES=25 # the timings shown, largest first

config=${JBT_DECK_CONFIG:-$HOME/.config/jig-boltgrip-toolkit/deck.env}
# shellcheck source=/dev/null
[[ -f $config ]] && . "$config"
module=${1:?usage: tools/deck-session.sh <module-folder-name> [commit-prefix]}
prefix=${2:-}
host=${JBT_DECK_HOST:-}
saved=${JBT_DECK_SAVED:-}
[[ -n $host && -n $saved ]] || {
	echo "Set JBT_DECK_HOST and JBT_DECK_SAVED (docs/standards.md, \"Working build\")." >&2
	exit 2
}
[[ $module =~ ^[A-Za-z0-9_]+$ ]] || {
	echo "The module folder name is letters, digits and underscores: $module" >&2
	exit 2
}

dir=$(mktemp -d)
file=$dir/$module.lua
# shellcheck disable=SC2029 # the path is meant to expand on this side
ssh -o BatchMode=yes -o ConnectTimeout=8 "$host" "cat '$saved/$module.lua'" >"$file" || {
	echo "Could not read $module.lua from the Deck ($host)." >&2
	exit 1
}
[[ -s $file ]] || {
	echo "$module.lua on the Deck is empty." >&2
	exit 1
}

# The last session whose header (a dated "session client=" line) names the commit, or the last one, to the next header.
range=$(awk -v prefix="$prefix" '
	open && $0 !~ /^"/ { end = NR - 1; open = 0 }
	/^"[0-9-]+ [0-9:]+ session client=/ {
		if (open) end = NR - 1
		open = prefix == "" || index($0, "addon=\\\"" prefix) > 0
		if (open) { start = NR; end = 0 }
	}
	END { if (start) print start, (open ? NR : end) }
' "$file")
[[ -n $range ]] || {
	echo "No session in $file${prefix:+ names the commit $prefix}." >&2
	exit 1
}
read -r first last <<<"$range"

# One line per entry: the quotes and the comma of the table taken off, an escaped quote made plain, a character masked.
# A stack stays on its line with \n marking its breaks.
session=$dir/session.txt
sed -n "${first},${last}p" "$file" | sed -E 's/\r$//; s/^"//; s/",?$//; s/\\"/"/g; s/character=("[^"]*"|[^ ]*)/character=<masked>/g' >"$session"

# The event name of each line: the words before its first key=value, the date of a header left off.
named() {
	awk '{
		line = $0
		sub(/^[0-9-]+ /, "", line)
		n = split(line, word, " ")
		name = ""
		for (i = 2; i <= n && word[i] !~ /=/ && word[i] != "|"; i++) name = name (name == "" ? "" : " ") word[i]
		if (word[2] ~ /^\[/) name = "(stack)"
		print name "\t" $0
	}' "$session"
}
unfold() { sed -E 's/\\n/\n      /g'; }

echo "## Session header"
head -n 1 "$session"
echo
echo "## Events by name"
named | cut -f1 | sort | uniq -c | sort -rn
echo
echo "## Faults (blocked, lua error, handler error) with their stacks"
named | awk -F'\t' '
	$1 == "(stack)" && want { print $2; want = 0; next }
	{ want = 0 }
	$1 ~ /(^|[ ])blocked$/ || $1 == "lua error" || $1 == "handler error" { print $2; want = 1 }
' | unfold
echo
echo "## Slow frames and peak rises"
named | awk -F'\t' '$1 == "slow frame" || $1 == "peak rose" { print $2 }'
echo
echo "## Timings by max_ms"
named | awk -F'\t' '$1 == "timing" {
	max = 0
	if (match($2, /max_ms=[0-9.]+/)) max = substr($2, RSTART + 7, RLENGTH - 7)
	print max "\t" $2
}' | sort -t "$(printf '\t')" -k1,1nr | cut -f2- | awk -v limit="$TIMING_LINES" 'NR <= limit'
echo
echo "## CPU and memory"
named | awk -F'\t' '$1 == "cpu" || $1 == "memory" { print $2 }'
echo
echo "## Tier counts"
named | awk -F'\t' '$1 == "slow frame" || $1 == "peak rose" {
	tier = "-"
	if (match($2, /tier=[a-z]+/)) tier = substr($2, RSTART + 5, RLENGTH - 5)
	count[$1 " " tier]++
} END { for (key in count) print count[key], key }' | sort -k2
echo
echo "$file"
