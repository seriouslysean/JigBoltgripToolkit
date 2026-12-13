#!/usr/bin/env bash
# Copies what the game saved on the Steam Deck to one folder on this machine, in one connection, and adds each module's
# new log lines to the log kept there. Every session reads that folder, so none logs in to the Deck for a log. It only
# reads from the Deck. The game writes its saved files at logout and reload, so run it when the owner asks or says
# they have played; the game may be running.
#   tools/deck-pull.sh
# The folder holds:
#   logs/<Module>.log   every line collected, each with its date; lines the game has dropped since stay
#   game/               the game's files as last copied: each module's saved variables, Logs/taint.log, Screenshots
#   taint/              each taint.log copied, named by the time the game last wrote it
#   pulls.log           each pull's start, seconds and what it added
# The Deck is named outside the repository: JBT_DECK_HOST, JBT_DECK_ADDONS and JBT_DECK_SAVED, from the environment or
# from the file JBT_DECK_CONFIG names (default ~/.config/jig-boltgrip-toolkit/deck.env). JBT_DECK_PULLS moves the folder
# (default ~/.local/share/jig-boltgrip-toolkit/deck); it holds character names, so it stays out of every repository.
# TOOLKIT_MODULES lists module roots (default: each folder beside the kit that embeds Libs/JigBoltgripToolkit).
set -euo pipefail

config=${JBT_DECK_CONFIG:-$HOME/.config/jig-boltgrip-toolkit/deck.env}
# shellcheck source=/dev/null
[[ -f $config ]] && . "$config"
host=${JBT_DECK_HOST:-}
addons=${JBT_DECK_ADDONS:-}
saved=${JBT_DECK_SAVED:-}
pulls=${JBT_DECK_PULLS:-$HOME/.local/share/jig-boltgrip-toolkit/deck}
[[ -n $host && -n $addons && -n $saved ]] || {
	echo "Set JBT_DECK_HOST, JBT_DECK_ADDONS and JBT_DECK_SAVED (docs/rules.md, \"Working build\")." >&2
	exit 2
}
root=${addons%/Interface/AddOns}
[[ $root != "$addons" && $saved == "$root"/* ]] || {
	echo "JBT_DECK_ADDONS must end in /Interface/AddOns, with JBT_DECK_SAVED under the same game folder." >&2
	exit 2
}
account=${saved#"$root"}

# The checkout's own folder, not a worktree's, has the modules beside it.
kit=$(cd "$(dirname "$0")/.." && pwd)
main=$(dirname "$(git -C "$kit" rev-parse --path-format=absolute --git-common-dir)")
roots=()
if [[ -n ${TOOLKIT_MODULES:-} ]]; then
	read -ra roots <<<"$TOOLKIT_MODULES"
else
	for lib in "$main"/../*/Libs/JigBoltgripToolkit; do
		[[ -d $lib ]] && roots+=("${lib%/Libs/*}")
	done
fi
modules=()
for folder in "${roots[@]}"; do
	for toc in "$folder"/*.toc; do
		[[ -f $toc ]] && modules+=("$(basename "$toc" .toc)")
	done
done
((${#modules[@]})) || {
	echo "No module found beside $main." >&2
	exit 2
}

mkdir -p "$pulls/logs" "$pulls/game" "$pulls/taint" "$pulls/seen"
chmod 700 "$pulls"
# One pull at a time: two would add the same lines twice.
mkdir "$pulls/lock" 2>/dev/null || {
	echo "Another pull is running (or one was cut off: remove $pulls/lock)." >&2
	exit 1
}
trap 'rmdir "$pulls/lock"' EXIT

# Each folder on the way to the saved variables has to be named for rsync to go down it.
filters=(--include=/Logs/ --include=/Logs/taint.log --include=/Screenshots/ "--include=/Screenshots/*")
part=""
while read -r -d / name; do
	[[ -n $name ]] || continue
	part+="/$name"
	filters+=("--include=$part/")
done <<<"$account/"
for module in "${modules[@]}"; do filters+=("--include=$account/$module.lua"); done

started=$(date '+%Y-%m-%d %H:%M:%S')
SECONDS=0
copied=$(rsync -rt --itemize-changes -e "ssh -o BatchMode=yes -o ConnectTimeout=8" "${filters[@]}" --exclude='*' "$host:$root/" "$pulls/game/") || {
	echo "Could not copy from the Deck." >&2
	exit 1
}
took=$SECONDS
count=$(grep -c '^>f' <<<"$copied" || true)

lua=$(command -v lua5.1 || command -v lua)
failed=0
summary=""
for module in "${modules[@]}"; do
	file=$pulls/game$account/$module.lua
	[[ -f $file ]] || continue
	if result=$("$lua" "$kit/tools/deck-collate.lua" "$file" "$pulls/seen/$module.lua" "$pulls/logs/$module.log"); then
		cp -p "$file" "$pulls/seen/$module.lua"
	else
		result="unreadable"
		failed=1
	fi
	echo "$module $result"
	summary+=" $module:${result// /,}"
done
taint=$pulls/game/Logs/taint.log
if [[ -s $taint ]]; then
	cp -p "$taint" "$pulls/taint/$(date -r "$taint" '+%Y-%m-%d_%H%M%S').log"
fi
echo "$started pull seconds=$took files=$count$summary" >>"$pulls/pulls.log"
echo "$count files in $took s, in $pulls"
exit "$failed"
