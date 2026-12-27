#!/usr/bin/env bash
# Has the Steam Deck keep a small copy of every save the game makes, so a log line is not lost when several saves pass
# between two pulls or the Mac is off. tools/deck-pull.sh collects the copies. Nothing stays running on the Deck: its own
# systemd starts this when the folder of saved variables changes, and it ends seconds later.
#   tools/deck-keep.sh install | status | remove     on the Mac; remove leaves the copies where they are
#   deck-keep.sh keep <saved variables> <copies>     on the Deck, run by systemd
# The Mac keeps its own saves the same way, every one of them, started by its launchd.
#   tools/deck-keep.sh mac install | status | remove
#   deck-keep.sh keep-each <WTF/Account> <copies>    on the Mac, run by launchd: a folder of copies for each account
# The Deck is named as for tools/deck-pull.sh, and the Mac's game folder as for tests/deploy.sh.
set -euo pipefail

NEWEST=200          # copies kept, about 1 MB each; 0 keeps them all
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
		# This file only: flushing the whole disk could hold up the game, and macOS has no sync for one file.
		[[ $(uname) == Darwin ]] || sync "$copies/partial"
		mv "$copies/partial" "$copies/$name.tar.gz"
		echo "$before" >"$copies/last"
		Prune "$copies"
	done
}

Prune() {
	local all=("$1"/*.tar.gz) newest=${JBT_KEEP_NEWEST:-$NEWEST} index
	((newest)) || return 0
	for ((index = 0; index < ${#all[@]} - newest; index++)); do rm -f "${all[index]}"; done
}

if [[ ${1:-} == keep && $# == 3 ]]; then
	Keep "$2" "$3"
	exit
fi
if [[ ${1:-} == keep-each && $# == 3 ]]; then
	failed=0
	for saved in "$2"/*/SavedVariables; do
		[[ -d $saved ]] || continue
		account=${saved%/SavedVariables}
		# A run of its own for each, so one that fails leaves the others their copy.
		/bin/bash "$0" keep "$saved" "$3/${account##*/}" || failed=1
	done
	exit "$failed"
fi

config=${JBT_DECK_CONFIG:-$HOME/.config/jig-boltgrip-toolkit/deck.env}
# shellcheck source=/dev/null
[[ -f $config ]] && . "$config"

Mac() {
	local addons=${JBT_MAC_ADDONS:-"/Applications/World of Warcraft/_forever_/Interface/AddOns"}
	local accounts=${addons%/Interface/AddOns}/WTF/Account home=$HOME/.local/share/jig-boltgrip-toolkit/mac
	local plist=$HOME/Library/LaunchAgents/jbt-keep.plist job watched folder wait
	job=gui/$(id -u)/jbt-keep
	case $1 in
	install)
		watched=
		for folder in "$accounts"/*/SavedVariables; do
			[[ -d $folder ]] && watched+="<string>$folder</string>"
		done
		[[ -n $watched ]] || {
			echo "No saved variables under $accounts: set JBT_MAC_ADDONS (docs/setup.md, \"Test copies\")." >&2
			return 2
		}
		[[ $accounts$watched$home != *[\&]* ]] || {
			echo "A folder's name has a character a launchd file reads as its own." >&2
			return 2
		}
		mkdir -p "$home/saves" "${plist%/*}"
		chmod 700 "$home"
		install -m 755 "$0" "$home/deck-keep.sh"
		cat >"$plist" <<UNIT
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>jbt-keep</string>
	<key>ProgramArguments</key>
	<array><string>/bin/bash</string><string>$home/deck-keep.sh</string><string>keep-each</string><string>$accounts</string><string>$home/saves</string></array>
	<key>EnvironmentVariables</key><dict><key>JBT_KEEP_NEWEST</key><string>0</string></dict>
	<key>WatchPaths</key><array>$watched</array>
	<key>RunAtLoad</key><true/>
	<key>ProcessType</key><string>Background</string>
	<key>LowPriorityIO</key><true/>
	<key>Nice</key><integer>19</integer>
	<key>Umask</key><integer>63</integer>
	<key>StandardErrorPath</key><string>$home/keep.log</string>
</dict>
</plist>
UNIT
		launchctl bootout "$job" 2>/dev/null || true
		# The old job is gone a moment after bootout answers.
		for ((wait = 0; wait < 30; wait++)); do
			launchctl print "$job" >/dev/null 2>&1 || break
			sleep 1
		done
		launchctl bootstrap "${job%/*}" "$plist"
		;;
	status)
		launchctl print "$job" | grep -E '^	(state|runs|last exit code) ='
		for folder in "$home"/saves/*/; do find "$folder" -name '*.tar.gz' | sort | tail -3; done
		du -sh "$home/saves"
		;;
	remove)
		launchctl bootout "$job" 2>/dev/null || true
		rm -f "$plist" "$home/deck-keep.sh"
		;;
	*)
		echo "usage: tools/deck-keep.sh mac install | status | remove" >&2
		return 2
		;;
	esac
}
if [[ ${1:-} == mac ]]; then
	Mac "${2:-}"
	exit
fi

host=${JBT_DECK_HOST:-}
saved=${JBT_DECK_SAVED:-}
[[ -n $host && -n $saved ]] || {
	echo "Set JBT_DECK_HOST and JBT_DECK_SAVED (docs/setup.md, \"Test copies\")." >&2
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
	echo "usage: tools/deck-keep.sh [mac] install | status | remove" >&2
	exit 2
	;;
esac
