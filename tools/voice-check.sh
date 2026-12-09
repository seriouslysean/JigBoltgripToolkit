#!/usr/bin/env bash
# Checks a player line before anyone reads it, with conformance's own text rules (tests/conformance.lua --text), then
# prints the voiced lines and plain notices of the modules beside the kit, so the draft is read against the register
# they use (.claude/skills/module-voice).
#   tools/voice-check.sh voiced <noise> <report>
#   tools/voice-check.sh <kind> <text>
# Kinds: notice, label, tooltip, note, heading, headingTooltip, choice, choiceDescription, sourceDescription, and
# command-<field> (description, note, label, button, usage). TOOLKIT_MODULES lists module roots (default: each folder
# beside the kit that embeds it). The exit is the check's: 0 when the line passes.
# Limits:
# - Only what conformance checks: the word list, sentence length, colons, end marks, Title Case, the options rules that
#   read one row's own text, other addons' names. The rest of "Voice" (beats, no subject, the noise for the line's
#   class, the device's terms, exact facts) and of "Plain text" (the game's own phrases) is judged by a person.
# - A format slot (%d, %s) is checked as written: the words that fill it at run time are not.
# - A notice beside the kit is listed only where its text is written in the call (tools/voice-lines.lua).
set -uo pipefail

kit=$(cd "$(dirname "$0")/.." && pwd)
[[ -d $HOME/.local/share/lua51/bin ]] && PATH="$HOME/.local/share/lua51/bin:$PATH"
lua=$(command -v lua5.1 || command -v lua)

(($# >= 2)) || {
	sed -n '5,6p' "$0" >&2
	exit 2
}

modules=()
if [[ -n ${TOOLKIT_MODULES:-} ]]; then
	read -ra modules <<<"$TOOLKIT_MODULES"
else
	for lib in "$kit"/../*/Libs/JigBoltgripToolkit/JigBoltgripToolkit.lua; do
		[[ -f $lib ]] && modules+=("$(cd "${lib%/Libs/*}" && pwd)")
	done
fi

echo "## The line"
echo
"$lua" "$kit/tests/conformance.lua" --text "$@"
status=$?
echo
"$lua" "$kit/tools/voice-lines.lua" "${modules[@]}"
exit "$status"
