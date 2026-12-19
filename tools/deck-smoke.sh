#!/usr/bin/env bash
# Judges a module's Deck smoke run from what tools/deck-pull.sh copied, so a copy is accepted only when the Gamepad UI
# path stays clean (docs/rules.md, "Working build"). It reads the pull folder only; run tools/deck-pull.sh first.
#   tools/deck-smoke.sh <Module> [<commit>]
# The run is the module's last session: its last "session" line in logs/<Module>.log, up to the log's end. With a commit,
# that session's build stamp has to start with it.
# Fails on any refusal after the run starts: a "blocked event=" or "interface blocked" line in the module's log, or a
# blocked line in the newest taint.log copy ("was blocked because of taint from", "has been blocked from an action").
# The second kind never reaches taint.log (docs/game.md, "Gamepad"), so both files are read.
# Exit 0 clean, 1 a refusal, 2 inconclusive: no session, the wrong build, or no taint.log copied since the run started.
# Run it on a run with only that module enabled: taint.log names any addon, and the run's refusals all count.
set -euo pipefail

module=${1:-}
want=${2:-}
[[ -n $module ]] || {
	echo "usage: tools/deck-smoke.sh <Module> [<commit>]" >&2
	exit 2
}
pulls=${JBT_DECK_PULLS:-$HOME/.local/share/jig-boltgrip-toolkit/deck}
log=$pulls/logs/$module.log
[[ -f $log ]] || {
	echo "inconclusive: no $log; run tools/deck-pull.sh" >&2
	exit 2
}

# "perf session" lines are the profiler's, not a load.
start=$(grep -n '^[0-9-]* [0-9:]* session ' "$log" | tail -1 || true)
[[ -n $start ]] || {
	echo "inconclusive: $module's log has no session line" >&2
	exit 2
}
line=${start%%:*}
header=${start#*:}
when=${header:0:19}
stamp=$(sed -n 's/.* addon="\([^ "]*\).*/\1/p' <<<"$header")
echo "run: $when build=${stamp:-unknown}"
if [[ -n $want && $stamp != "$want"* ]]; then
	echo "inconclusive: the last session ran ${stamp:-an unstamped build}, not $want" >&2
	exit 2
fi

failed=0
while IFS= read -r hit; do
	echo "blocked (log): $hit"
	failed=1
done < <(tail -n "+$line" "$log" | grep -E ' (blocked event=|interface blocked )' || true)

# The game starts taint.log afresh each session, and each copy is named by the time the game last wrote it. Read every
# copy written since the run started, only for lines up to the module's last line, so a later session without the
# module is left out. taint.log lines start "MM/DD HH:MM:SS.mmm"; both ends are written that way and compared as text.
last=$(tail -1 "$log")
from="${when:5:2}/${when:8:2} ${when:11:8}"
to="${last:5:2}/${last:8:2} ${last:11:8}"
since=${when:0:10}_${when:11:2}${when:14:2}${when:17:2}
copies=()
for copy in "$pulls"/taint/*.log; do
	[[ -f $copy && ! $(basename "$copy" .log) < "$since" ]] && copies+=("$copy")
done
((${#copies[@]})) || {
	echo "inconclusive: no taint.log copied since $when" >&2
	exit 2
}
while IFS= read -r hit; do
	echo "blocked (taint.log): $hit"
	failed=1
done < <(awk -v from="$from" -v to="$to" '{ at = substr($0, 1, 14) } at >= from && at <= to && /was blocked because of taint from|has been blocked from an action/' "${copies[@]}")

if ((failed)); then
	echo "FAIL $module: refused under the run above"
	exit 1
fi
echo "ok $module: no refusal since $when"
