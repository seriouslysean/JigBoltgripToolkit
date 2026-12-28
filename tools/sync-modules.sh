#!/usr/bin/env bash
# Brings each module's embedded kit up to this checkout in one command, so a kit merge does not leave every module's
# scripts/check failing until its files are copied by hand (docs/setup.md, "Newer kit"): the kit's Lua files and the shared
# files of tests/ byte for byte, the skeleton's two deploy scripts, the TOC's addon menu lines, and the first ## section of
# AGENTS.md, which is tests/agents-opening.md. Then it runs each module's scripts/check and prints one line per module. It
# also points the module's workflows at this checkout's commit, the one pin every module shares, which the release job
# compares the embedded files against. Nothing else in a module changes, and git there only reads and stages a new script:
# a module may be dirty, on a feature branch, with another session in it.
#   tools/sync-modules.sh [--dry-run | --check | --no-check]
# TOOLKIT_MODULES lists module roots (default: each folder beside the kit that embeds Libs/JigBoltgripToolkit).
# --dry-run (or --check) lists what differs, with each module's kit MINOR, workflow pin and newest released kit, and
# changes nothing.
# --no-check copies and runs no check, for a module that is pushed next: its pre-push hook runs scripts/check.
set -euo pipefail

kit=$(cd "$(dirname "$0")/.." && pwd)
dry=0
run=1
case ${1:-} in
'') ;;
--dry-run | --check) dry=1 ;;
--no-check) run=0 ;;
*)
	echo "usage: tools/sync-modules.sh [--dry-run | --check | --no-check]" >&2
	exit 2
	;;
esac

# The lists live in conformance, which checks them in every module; reading them here leaves no second copy to drift.
list() { sed -n "/^local $1 = {/,/}/p" "$kit/tests/conformance.lua" | grep -oE '"[^"]+"' | tr -d '"'; }
mapfile -t core < <(list KIT_FILES)
mapfile -t shared < <(list SHARED)
((${#core[@]} && ${#shared[@]})) || {
	echo "tests/conformance.lua lists no KIT_FILES or SHARED files" >&2
	exit 2
}
files=("${core[@]}")
for name in "${shared[@]}"; do files+=("tests/$name"); done
for file in "${files[@]}" tests/agents-opening.md; do
	[[ -f $kit/$file ]] || {
		echo "the kit has no $file" >&2
		exit 2
	}
done

minor() { grep -m1 -oE 'MAJOR, MINOR = "[^"]+", [0-9]+' "$1" | grep -oE '[0-9]+$' || true; }
kitMinor=$(minor "$kit/JigBoltgripToolkit.lua")
pin=$(git -C "$kit" rev-parse HEAD)
uses='seriouslysean/JigBoltgripToolkit/\.github/workflows/module-(ci|release)\.yml@'

# The commits the module's workflows call the kit's at, short and comma separated, or "none".
pins() {
	local found
	found=$(grep -ohE "${uses}[0-9a-f]{40}" "$1"/.github/workflows/*.yml 2>/dev/null | grep -oE '[0-9a-f]{40}$' | sort -u | cut -c1-7 | paste -sd, -)
	echo "${found:-none}"
}
# The newest kit MINOR a release of the module put in players' hands (tests/released.txt), or "none".
released() {
	local found
	found=$(awk -v name="$1" '!/^#/ && index($0, " " name " v") { print $2 }' "$kit/tests/released.txt" | sort -n | tail -1)
	echo "${found:-none}"
}

modules=()
if [[ -n ${TOOLKIT_MODULES:-} ]]; then
	read -ra modules <<<"$TOOLKIT_MODULES"
else
	for lib in "$kit"/../*/Libs/JigBoltgripToolkit; do
		[[ -d $lib ]] && modules+=("$(cd "${lib%/Libs/*}" && pwd)")
	done
fi

# AGENTS.md with its first ## section swapped for the kit's opening; the blank lines that followed the section stay.
reopen() {
	awk -v opening="$kit/tests/agents-opening.md" '
		BEGIN {
			while ((getline line < opening) > 0) text[++n] = line
			while (n > 0 && text[n] ~ /^[[:space:]]*$/) n--
		}
		/^## / && state == 0 {
			for (i = 1; i <= n; i++) print text[i]
			state = 1
			next
		}
		/^## / && state == 1 { for (i = 0; i < blank; i++) print ""; state = 2 }
		state == 1 { if ($0 ~ /^[[:space:]]*$/) blank++; else blank = 0; next }
		{ print }
		END { if (state == 1) for (i = 0; i < blank; i++) print "" }
	' "$1"
}

# The TOC with the game's addon menu pointed at the core's three functions: any earlier AddonCompartmentFunc lines go,
# and the kit's follow the IconTexture line, else the Version line (conformance asks for these exact values).
remenu() {
	awk '
		/^## AddonCompartmentFunc/ { next }
		{ print }
		/^## IconTexture:/ { put() }
		/^## Version:/ { version = NR }
		function put() {
			if (done) return
			print "## AddonCompartmentFunc: JigBoltgripToolkit_OnAddonCompartmentClick"
			print "## AddonCompartmentFuncOnEnter: JigBoltgripToolkit_OnAddonCompartmentEnter"
			print "## AddonCompartmentFuncOnLeave: JigBoltgripToolkit_OnAddonCompartmentLeave"
			done = 1
		}
	' "$1" >"$tmp/menu"
	# No IconTexture line: a second pass puts them after Version.
	if ! grep -q '^## AddonCompartmentFunc:' "$tmp/menu"; then
		awk '
			{ print }
			/^## Version:/ && !done {
				print "## AddonCompartmentFunc: JigBoltgripToolkit_OnAddonCompartmentClick"
				print "## AddonCompartmentFuncOnEnter: JigBoltgripToolkit_OnAddonCompartmentEnter"
				print "## AddonCompartmentFuncOnLeave: JigBoltgripToolkit_OnAddonCompartmentLeave"
				done = 1
			}
		' "$tmp/menu" >"$tmp/menu2"
		mv "$tmp/menu2" "$tmp/menu"
	fi
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0
for root in "${modules[@]}"; do
	name=$(basename "$root")
	lib=$root/Libs/JigBoltgripToolkit
	if [[ ! -f $lib/Work.lua ]] || grep -q 'JigBoltgripToolkit-1\.0' "$lib/JigBoltgripToolkit.lua" 2>/dev/null; then
		echo "$name: skipped, it embeds the one-file kit"
		continue
	fi
	theirs=$(minor "$lib/JigBoltgripToolkit.lua")
	if [[ -z $theirs ]] || ((theirs > kitMinor)); then
		echo "$name: skipped, its core MINOR ${theirs:-unknown} is above this checkout's $kitMinor"
		continue
	fi

	changed=()
	for file in "${files[@]}"; do
		cmp -s "$kit/$file" "$lib/$file" 2>/dev/null || changed+=("$file")
	done
	agents=""
	if [[ -f $root/AGENTS.md ]]; then
		if ! grep -q '^## ' "$root/AGENTS.md"; then
			echo "$name: AGENTS.md has no ## section, so its opening is left to hand"
		else
			reopen "$root/AGENTS.md" >"$tmp/agents"
			cmp -s "$tmp/agents" "$root/AGENTS.md" || agents=1
		fi
	fi
	[[ -n $agents ]] && changed+=("AGENTS.md")
	# The device copy scripts are the skeleton's in every module (conformance), so a new one reaches every module here.
	for script in scripts/deploy-deck scripts/deploy-mac; do
		cmp -s "$kit/skeleton/$script" "$root/$script" 2>/dev/null || changed+=("$script")
	done
	tocs=("$root"/*.toc)
	toc=""
	if [[ ${#tocs[@]} -eq 1 && -f ${tocs[0]} ]]; then
		toc=${tocs[0]}
		remenu "$toc"
		cmp -s "$tmp/menu" "$toc" || changed+=("$(basename "$toc")")
	fi
	workflows=()
	for workflow in "$root"/.github/workflows/*.yml; do
		[[ -f $workflow ]] || continue
		if grep -oE "${uses}[0-9a-f]{40}" "$workflow" | grep -v "@$pin$" >/dev/null; then
			workflows+=("$workflow")
			changed+=(".github/workflows/$(basename "$workflow")")
		fi
	done

	if ((dry)); then
		facts="kit $theirs, pin $(pins "$root"), released $(released "$name")"
		if ((${#changed[@]})); then
			printf '%s: differs (%d): %s; %s\n' "$name" "${#changed[@]}" "${changed[*]}" "$facts"
		else
			echo "$name: unchanged; $facts"
		fi
		continue
	fi

	mkdir -p "$lib/tests"
	for file in "${changed[@]}"; do
		# Written in place, so the module's file modes and links stay as they are.
		if [[ $file == AGENTS.md ]]; then
			cat "$tmp/agents" >"$root/AGENTS.md"
		elif [[ $file == scripts/* ]]; then
			new=0
			[[ -f $root/$file ]] || new=1
			mkdir -p "$root/scripts"
			cat "$kit/skeleton/$file" >"$root/$file"
			# A new script is staged executable, since a linked checkout keeps core.fileMode false (rules.md, "Checks").
			if ((new)); then
				chmod +x "$root/$file"
				if git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then git -C "$root" update-index --add --chmod=+x "$file"; fi
			fi
		elif [[ -n $toc && $file == "$(basename "$toc")" ]]; then
			cat "$tmp/menu" >"$toc"
		elif [[ $file != .github/* ]]; then
			cat "$kit/$file" >"$lib/$file"
		fi
	done
	for workflow in "${workflows[@]}"; do
		sed -E "s#(${uses})[0-9a-f]{40}#\\1$pin#g" "$workflow" >"$tmp/workflow"
		cat "$tmp/workflow" >"$workflow"
	done
	state=unchanged
	((${#changed[@]})) && state="synced (${#changed[@]}): ${changed[*]}"

	if ((run == 0)); then
		echo "$name: $state; scripts/check left to the push"
		continue
	fi
	if [[ -x $root/scripts/check ]]; then
		code=0
		(cd "$root" && scripts/check >"$tmp/check" 2>&1) || code=$?
	else
		code=127
		echo "no executable scripts/check" >"$tmp/check"
	fi
	echo "$name: $state; scripts/check exit $code"
	if ((code)); then
		failed=1
		grep -E '^(FAIL|The checks need)' "$tmp/check" | sed 's/^/    /' || true
	fi
done
exit "$failed"
