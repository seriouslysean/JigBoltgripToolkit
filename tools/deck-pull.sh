#!/usr/bin/env bash
# Copies what the game saved on the Steam Deck to one folder on this machine, in one connection, and adds each module's
# new log lines to the log kept there. Every session reads that folder, so none logs in to the Deck for a log. It only
# reads from the Deck. The game writes its saved files at logout and reload, so run it when asked or once
# a session on the Deck is over; the game may be running.
#   tools/deck-pull.sh
# The folder holds:
#   logs/<Module>.log   every line collected, each with its date; lines the game has dropped since stay
#   game/               the game's files as last copied: each module's saved variables and TOC, Logs/taint.log, Screenshots
#   game/<app id>/screenshots/  the Deck's Steam captures (Steam + R1), named by the time taken; tools/captures.sh lists them by session
#   game/jbt-saves/     every save the Deck kept since (tools/deck-keep.sh); those the Deck has dropped stay
#   taint/              each taint.log copied, named by the time the game last wrote it
#   pulls.log           each pull's start, seconds and what it added
# Each module's line ends with its copy's version on the Deck, a test copy's commit against origin/main as last fetched here.
# The Deck is named outside the repository: JBT_DECK_HOST, JBT_DECK_ADDONS and JBT_DECK_SAVED, from the environment or
# from the file JBT_DECK_CONFIG names (default ~/.config/jig-boltgrip-toolkit/deck.env). JBT_DECK_PULLS moves the folder
# (default ~/.local/share/jig-boltgrip-toolkit/deck); it holds character names, so it stays out of every repository.
# JBT_DECK_STEAM_SHOTS, if set, is the game's Steam screenshot folder's parent on the Deck, from the home folder
# (.local/share/Steam/userdata/<steam id>/760/remote/<app id>).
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
	echo "Set JBT_DECK_HOST, JBT_DECK_ADDONS and JBT_DECK_SAVED (docs/setup.md, \"Test copies\")." >&2
	exit 2
}
root=${addons%/Interface/AddOns}
steam=${JBT_DECK_STEAM_SHOTS:-}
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
modules=() homes=()
for folder in "${roots[@]}"; do
	for toc in "$folder"/*.toc; do
		[[ -f $toc ]] && modules+=("$(basename "$toc" .toc)") && homes+=("$folder")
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
filters=(--include=/jbt-saves/ "--include=/jbt-saves/*.tar.gz" --include=/Logs/ --include=/Logs/taint.log --include=/Screenshots/ "--include=/Screenshots/*")
part=""
while read -r -d / name; do
	[[ -n $name ]] || continue
	part+="/$name"
	filters+=("--include=$part/")
done <<<"$account/"
filters+=(--include=/Interface/ --include=/Interface/AddOns/)
for module in "${modules[@]}"; do
	filters+=("--include=$account/$module.lua" "--include=/Interface/AddOns/$module/" "--include=/Interface/AddOns/$module/$module.toc")
done
sources=("$host:$root/" ":.local/share/jbt-saves")
if [[ -n $steam ]]; then
	app=${steam##*/}
	filters+=("--include=/$app/" "--include=/$app/screenshots/" "--include=/$app/screenshots/*.jpg")
	sources+=(":$steam")
fi

started=$(date '+%Y-%m-%d %H:%M:%S')
SECONDS=0
pull=(rsync -rt --itemize-changes -e "ssh -o BatchMode=yes -o ConnectTimeout=8" "${filters[@]}" --exclude='*'
	--ignore-missing-args "${sources[@]}" "$pulls/game/")
copied=$("${pull[@]}") || {
	echo "Could not copy from the Deck." >&2
	exit 1
}
took=$SECONDS
count=$(grep -c '^>f' <<<"$copied" || true)

lua=$(command -v lua5.1 || command -v lua)
failed=0
Collate() { "$lua" "$kit/tools/deck-collate.lua" "$1" "$pulls/seen/$2.lua" "$pulls/logs/$2.log"; }

# The commit in the copied TOC's version (tests/deploy.sh), and how many commits it lacks of main's and main of its.
Copied() {
	local toc=$pulls/game/Interface/AddOns/$1/$1.toc stamp full counts behind ahead
	[[ -f $toc ]] || return 0
	read -r _ _ stamp full _ < <(grep '^## Version:' "$toc")
	# A released copy names no commit.
	if [[ -n $full ]] && counts=$(git -C "$2" rev-list --left-right --count "origin/main...$full" -- 2>/dev/null); then
		read -r behind ahead <<<"$counts"
		echo " copy=${stamp%@*} behind=$behind ahead=$ahead"
	else
		echo " copy=${stamp%@*}"
	fi
}

# The saves between the last pull and this one, oldest first, then the files as they are now. A save no newer than what
# was last collated is passed over: its lines are in already.
last=$(cat "$pulls/seen/last-save" 2>/dev/null || true)
for save in "$pulls"/game/jbt-saves/*.tar.gz; do
	name=${save##*/}
	[[ -f $save && $name > $last ]] || continue
	rm -rf "$pulls/unpacked"
	mkdir "$pulls/unpacked"
	if tar -C "$pulls/unpacked" -xzf "$save"; then
		for module in "${modules[@]}"; do
			file=$pulls/unpacked/$module.lua
			[[ -f $file && $file -nt $pulls/seen/$module.lua ]] || continue
			if result=$(Collate "$file" "$module"); then
				cp -p "$file" "$pulls/seen/$module.lua"
				echo "$module $result save=${name%.tar.gz}"
			else
				# The save stays in game/jbt-saves; a pull that went on quietly would lose its lines unseen.
				echo "$module unreadable save=${name%.tar.gz}, kept in $pulls/game/jbt-saves" >&2
				failed=1
			fi
		done
	else
		echo "$name does not unpack" >&2
		failed=1
	fi
	echo "$name" >"$pulls/seen/last-save"
done
rm -rf "$pulls/unpacked"

summary=""
for index in "${!modules[@]}"; do
	module=${modules[index]}
	file=$pulls/game$account/$module.lua
	[[ -f $file ]] || continue
	if result=$(Collate "$file" "$module"); then
		cp -p "$file" "$pulls/seen/$module.lua"
	else
		result="unreadable"
		failed=1
	fi
	echo "$module $result$(Copied "$module" "${homes[index]}")"
	summary+=" $module:${result// /,}"
done
taint=$pulls/game/Logs/taint.log
if [[ -s $taint ]]; then
	cp -p "$taint" "$pulls/taint/$(date -r "$taint" '+%Y-%m-%d_%H%M%S').log"
fi
echo "$started pull seconds=$took files=$count$summary" >>"$pulls/pulls.log"
echo "$count files in $took s, in $pulls"
exit "$failed"
