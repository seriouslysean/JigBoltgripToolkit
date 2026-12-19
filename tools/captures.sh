#!/usr/bin/env bash
# Lists every game capture taken on the Deck or the Mac since a module's session last marked them read, each under the
# session it fell in, so a test's captures are all read and none from an older run is taken for a new one.
#   tools/captures.sh deck|mac <Module> [--mark]
# Each line: the capture's time, the session it fell in (its start and build) and the capture's full path.
# --mark records the newest listed capture as read; the next run lists only later ones. With no mark yet it lists from
# the module's last session.
# Deck: run tools/deck-pull.sh first. It reads the pull folder (JBT_DECK_PULLS): logs/<Module>.log, the Steam captures
# in game/<app id>/screenshots/ (YYYYMMDDHHMMSS_N.jpg) and the game's own in game/Screenshots/.
# Mac: the game folder above JBT_MAC_ADDONS (default the Forever client's): Screenshots/ and the module's saved file
# under WTF/Account/*/SavedVariables/, the most recently written if there are several.
# Marks live in JBT_CAPTURES_SEEN (default ~/.local/share/jig-boltgrip-toolkit/captures), one file per device and module.
set -euo pipefail

device=${1:-}
module=${2:-}
mark=${3:-}
[[ ($device == deck || $device == mac) && -n $module && (-z $mark || $mark == --mark) ]] || {
	echo "usage: tools/captures.sh deck|mac <Module> [--mark]" >&2
	exit 2
}
seen=${JBT_CAPTURES_SEEN:-$HOME/.local/share/jig-boltgrip-toolkit/captures}

# Session starts, "YYYYMMDDHHMMSS build", oldest first. "perf session" lines are the profiler's, not a load.
if [[ $device == deck ]]; then
	pulls=${JBT_DECK_PULLS:-$HOME/.local/share/jig-boltgrip-toolkit/deck}
	log=$pulls/logs/$module.log
	[[ -f $log ]] || {
		echo "No $log: run tools/deck-pull.sh." >&2
		exit 2
	}
	sessions=$(sed -nE 's/^([0-9]{4})-([0-9]{2})-([0-9]{2}) ([0-9]{2}):([0-9]{2}):([0-9]{2}) session .*addon="([^ "]*).*/\1\2\3\4\5\6 \7/p' "$log")
	shots=("$pulls"/game/*/screenshots/*.jpg "$pulls"/game/Screenshots/*.jpg)
else
	addons=${JBT_MAC_ADDONS:-"/Applications/World of Warcraft/_forever_/Interface/AddOns"}
	game=${addons%/Interface/AddOns}
	saved=$(find "$game/WTF/Account" -path '*/SavedVariables/*' -name "$module.lua" 2>/dev/null | while IFS= read -r file; do
		echo "$(stat -f %m "$file") $file"
	done | sort -n | tail -1 | cut -d' ' -f2-)
	[[ -n $saved ]] || {
		echo "No saved file for $module under $game/WTF/Account." >&2
		exit 2
	}
	# The saved file holds each log line as a Lua string, its quotes escaped.
	sessions=$(grep -oE '"[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9:]{8} session [^"]*addon=\\"[^ \\]*' "$saved" |
		sed -E 's/^"([0-9]{4})-([0-9]{2})-([0-9]{2}) ([0-9]{2}):([0-9]{2}):([0-9]{2}) .*addon=\\"(.*)/\1\2\3\4\5\6 \7/')
	shots=("$game"/Screenshots/*.jpg)
fi

# A capture's time from its name: YYYYMMDDHHMMSS_N (Steam) or WoWScrnShot_MMDDYY_HHMMSS (the game).
list=()
for shot in "${shots[@]}"; do
	[[ -f $shot ]] || continue
	name=$(basename "$shot" .jpg)
	if [[ $name =~ ^([0-9]{14})_[0-9]+$ ]]; then
		list+=("${BASH_REMATCH[1]} $shot")
	elif [[ $name =~ ^WoWScrnShot_([0-9]{2})([0-9]{2})([0-9]{2})_([0-9]{6})$ ]]; then
		list+=("20${BASH_REMATCH[3]}${BASH_REMATCH[1]}${BASH_REMATCH[2]}${BASH_REMATCH[4]} $shot")
	fi
done

file=$seen/$device-$module
if [[ -f $file ]]; then
	since=$(<"$file")
else
	since=$(tail -1 <<<"$sessions" | cut -d' ' -f1)
	since=${since:-0}
fi

Pretty() { echo "${1:0:4}-${1:4:2}-${1:6:2} ${1:8:2}:${1:10:2}:${1:12:2}"; }
newest=""
count=0
while IFS=' ' read -r when shot; do
	[[ -n $when && $when > $since ]] || continue
	# The session a capture fell in is the last one that started at or before it.
	session=$(awk -v at="$when" '$1 <= at { last = $0 } END { print last }' <<<"$sessions")
	if [[ -n $session ]]; then
		echo "$(Pretty "$when")  session $(Pretty "${session%% *}") ${session#* }  $shot"
	else
		echo "$(Pretty "$when")  before any session  $shot"
	fi
	newest=$when
	count=$((count + 1))
done < <(((${#list[@]})) && printf '%s\n' "${list[@]}" | sort)

if ((count == 0)); then
	echo "No captures since $(Pretty "$since")."
	exit 0
fi
echo "$count captures since $(Pretty "$since"). Read every one before answering, then run again with --mark."
if [[ $mark == --mark ]]; then
	mkdir -p "$seen"
	echo "$newest" >"$file"
	echo "Marked read up to $(Pretty "$newest")."
fi
