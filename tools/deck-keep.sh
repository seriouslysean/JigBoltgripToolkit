#!/usr/bin/env bash
# Has the Steam Deck keep a small copy of every save the game makes, so a log line is not lost when several saves pass
# between two pulls or the Mac is off. tools/deck-pull.sh collects the copies. Nothing stays running on the Deck: its own
# systemd starts this when the folder of saved variables changes, and it ends seconds later.
#   tools/deck-keep.sh install | status | remove     on the Mac; remove leaves the copies where they are
#   deck-keep.sh keep <saved variables> <copies>     on the Deck, run by systemd
# The Deck is named as for tools/deck-pull.sh.
set -euo pipefail

NEWEST=200          # copies kept, about 1 MB each
MIN_FREE_KB=5000000 # no copy is made with less of the disk free

# The saved files that hold a toolkit log: "logLevel" is the kit's, "devLog" the same from a kit before MINOR 156.
Logged() {
	files=()
	local file
	for file in "$1"/*.lua; do
		if [[ -f $file ]] && grep -qE '^\["(logLevel"\] = "(release|beta|working)",|devLog"\] = \{)' "$file"; then files+=("${file##*/}"); fi
	done
}

Keep() {
	local saved=$1 copies=$2 settle=${JBT_KEEP_SETTLE:-5} before after name
	mkdir -p "$copies"
	chmod 700 "$copies"
	while :; do
		# The game writes its files one after another.
		sleep "$settle"
		Logged "$saved"
		((${#files[@]})) || return 0
		before=$(cd "$saved" && cksum "${files[@]}")
		[[ $before != "$(cat "$copies/last" 2>/dev/null)" ]] || return 0
		if (($(df -Pk "$copies" | awk 'NR == 2 { print $4 }') < ${JBT_KEEP_MIN_FREE_KB:-$MIN_FREE_KB})); then
			echo "Too little of the disk is free: no copy made." >&2
			return 1
		fi
		name=$(date -u '+%Y-%m-%d_%H%M%SZ')
		tar -C "$saved" -czf "$copies/partial" "${files[@]}"
		after=$(cd "$saved" && cksum "${files[@]}")
		# The game wrote during the copy: wait, and take it again.
		[[ $before == "$after" ]] || continue
		# This file only: flushing the whole disk could hold up the game.
		sync "$copies/partial"
		mv "$copies/partial" "$copies/$name.tar.gz"
		echo "$before" >"$copies/last"
		Prune "$copies"
	done
}

Prune() {
	local all=("$1"/*.tar.gz) newest=${JBT_KEEP_NEWEST:-$NEWEST} index
	for ((index = 0; index < ${#all[@]} - newest; index++)); do rm -f "${all[index]}"; done
}

if [[ ${1:-} == keep && $# == 3 ]]; then
	Keep "$2" "$3"
	exit
fi

config=${JBT_DECK_CONFIG:-$HOME/.config/jig-boltgrip-toolkit/deck.env}
# shellcheck source=/dev/null
[[ -f $config ]] && . "$config"
host=${JBT_DECK_HOST:-}
saved=${JBT_DECK_SAVED:-}
[[ -n $host && -n $saved ]] || {
	echo "Set JBT_DECK_HOST and JBT_DECK_SAVED (docs/rules.md, \"Working build\")." >&2
	exit 2
}
[[ $saved != *[%\"\\\$]* ]] || {
	echo "JBT_DECK_SAVED has a character a systemd unit reads as its own." >&2
	exit 2
}
Deck() { ssh -o BatchMode=yes -o ConnectTimeout=8 "$host" "$1"; }
home=.local/share/jbt-saves
units=.config/systemd/user

case ${1:-} in
install)
	Deck "mkdir -p $home $units && cat >$home/deck-keep.sh && chmod 755 $home/deck-keep.sh" <"$0"
	Deck "cat >$units/jbt-keep.service" <<UNIT
[Unit]
Description=Keep a copy of the addon logs the game just saved

[Service]
Type=oneshot
ExecStart=/bin/bash %h/$home/deck-keep.sh keep "$saved" %h/$home
Nice=19
IOSchedulingClass=idle
TimeoutStartSec=120

# Once as the Deck starts, for a save it was turned off too soon after.
[Install]
WantedBy=default.target
UNIT
	Deck "cat >$units/jbt-keep.path" <<UNIT
[Unit]
Description=Watch the game's saved variables

[Path]
PathChanged=$saved

[Install]
WantedBy=default.target
UNIT
	Deck "systemctl --user daemon-reload && systemctl --user enable jbt-keep.service jbt-keep.path && systemctl --user restart jbt-keep.path && systemctl --user start jbt-keep.service"
	;;
status)
	Deck "systemctl --user is-active jbt-keep.path; systemctl --user show jbt-keep.service -p Result -p ExecMainStartTimestamp -p CPUUsageNSec -p MemoryPeak; ls $home | grep gz | tail -3; du -sh $home"
	;;
remove)
	Deck "systemctl --user disable --now jbt-keep.path jbt-keep.service; rm -f $units/jbt-keep.path $units/jbt-keep.service $home/deck-keep.sh; systemctl --user daemon-reload"
	;;
*)
	echo "usage: tools/deck-keep.sh install | status | remove" >&2
	exit 2
	;;
esac
