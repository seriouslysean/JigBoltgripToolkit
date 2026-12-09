#!/usr/bin/env bash
# Checks a player line before anyone reads it, with conformance's own text rules (tests/conformance.lua --text), then
# prints the voiced lines and plain notices of the modules beside the kit, so the draft is read against the register
# they use (.claude/skills/module-voice).
#   tools/voice-check.sh voiced <noise> <report> [<reportOne>]
#   tools/voice-check.sh <kind> <text>
# Kinds: notice, label, tooltip, note, heading, headingTooltip, choice, choiceDescription, sourceDescription, and
# command-<field> (description, note, label, button, usage). A Blizzard global string's name as the text passes as
# Blizzard's own words. TOOLKIT_MODULES lists module roots split on spaces, as
# tools/client-audit.sh reads it, so a root whose path holds a space cannot be named there. By default: each folder
# beside the kit that is a repository's own checkout and embeds the kit; a linked worktree or a copy without .git
# would list a module twice. Exit: 0 when the line passes, 1 when a rule fails, 2 on a usage error or no module found,
# 3 when a module's Voice.lua does not load.
# Limits:
# - Only what conformance checks: the word list, sentence length, colons, end marks, Title Case, the options rules that
#   read one row's own text, other addons' names. The rest of "Voice" (beats, no subject, the noise for the line's
#   class, the device's terms, exact facts) and of "Plain text" (the game's own phrases) is judged by a person.
# - A rule that reads a row's text beside another part of the page is not run: a tooltip that repeats its label, a
#   label the same as its heading, a choice tooltip opening "Choose", a note on a keybinding row, the count of stops. The
#   module's scripts/check finds these once the row exists.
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
		[[ -f $lib ]] || continue
		dir=$(cd "${lib%/Libs/*}" && pwd -P)
		[[ -e $dir/.git && $(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) == "$dir" ]] || continue
		[[ $(git -C "$dir" rev-parse --git-dir) == "$(git -C "$dir" rev-parse --git-common-dir)" ]] && modules+=("$dir")
	done
fi

echo "## The line"
echo
"$lua" "$kit/tests/conformance.lua" --text "$@"
status=$?
echo
# Bash 3.2, macOS's own, takes an empty array as unset under set -u.
"$lua" "$kit/tools/voice-lines.lua" ${modules[@]+"${modules[@]}"}
listing=$?
# A usage error first, then a listing that is missing or incomplete, then the rules' result.
((status == 2)) && exit 2
((listing != 0)) && exit "$listing"
exit "$status"
