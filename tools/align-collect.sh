#!/usr/bin/env bash
# Prints one module's shape beside its sibling modules', so a review judges alignment from facts (rules.md, Part 1,
# rule 7): the files, the headings of AGENTS.md and docs/, the module record's fields, the commands, how functions and
# locals are named, each Lua file's opening comment, and the specs. Siblings are the folders beside the module whose TOC
# loads the kit's work file. Everything is read from each repository's HEAD; nothing is written.
#   tools/align-collect.sh <module-root>
# Limits: a command whose action is computed at run time is not listed; names are read by pattern, not parsed; a path
# with a space is cut at it; only top-level describe blocks are listed.
set -uo pipefail

LISTED=12 # names shown for each naming form a module departs on

root=$(cd "${1:?usage: tools/align-collect.sh <module-root>}" && pwd) || exit 2
embeds() { git -C "$1" ls-tree --name-only HEAD 2>/dev/null | grep '\.toc$' | while read -r toc; do
	git -C "$1" show "HEAD:$toc" | grep 'Libs.JigBoltgripToolkit.Work\.lua' >/dev/null && echo yes && break
done; }
[[ $(embeds "$root") == yes ]] || {
	echo "$root is not a toolkit module: no TOC at HEAD loads Libs\\JigBoltgripToolkit\\Work.lua." >&2
	exit 2
}
modules=("$root")
for dir in "$(dirname "$root")"/*/; do
	dir=${dir%/}
	[[ $dir == "$root" || ! -d $dir/.git && ! -f $dir/.git ]] && continue
	# A linked worktree is a second copy of a module already listed.
	[[ $(git -C "$dir" rev-parse --git-dir) == "$(git -C "$dir" rev-parse --git-common-dir)" ]] || continue
	[[ $(embeds "$dir") == yes ]] && modules+=("$dir")
done

files() { git -C "$1" ls-tree -r --name-only HEAD | grep -v '^Libs/'; }
show() { git -C "$1" show "HEAD:$2"; }
sources() { files "$1" | grep '\.lua$' | grep -v '^tests/'; }
row() {
	local name=$1
	shift
	printf '| %s |' "$name"
	printf ' %s |' "$@"
	echo
}
header() {
	local dir names=() rules=()
	for dir in "${modules[@]}"; do
		names+=("$(basename "$dir")")
		rules+=("---")
	done
	row "$1" "${names[@]}"
	row "---" "${rules[@]}"
}

printf '# Alignment facts:'
for dir in "${modules[@]}"; do printf ' %s %s;' "$(basename "$dir")" "$(git -C "$dir" rev-parse --short HEAD)"; done
echo
echo
echo "## Files"
all=$(for dir in "${modules[@]}"; do files "$dir"; done | sort | uniq -c)
echo "In every module: $(awk -v n=${#modules[@]} '$1 == n { printf "%s ", $2 }' <<<"$all")"
echo
header "In some"
while read -r _ path; do
	marks=()
	for dir in "${modules[@]}"; do
		if files "$dir" | grep -xF "$path" >/dev/null; then marks+=(x); else marks+=(-); fi
	done
	row "\`$path\`" "${marks[@]}"
done < <(awk -v n=${#modules[@]} '$1 > 1 && $1 < n' <<<"$all")
echo
echo "Only in one:"
for dir in "${modules[@]}"; do
	only=$(awk '$1 == 1 { print $2 }' <<<"$all" | grep -xF -f <(files "$dir") | tr '\n' ' ')
	echo "- $(basename "$dir"): ${only:-none}"
done

echo
echo "## Headings"
# Headings outside code fences, levels 1 to 3, in order; the decisions folder is the kit's.
headings() { show "$1" "$2" 2>/dev/null | awk '/^[[:space:]]*(```|~~~)/ { fenced = !fenced } !fenced && /^#{1,3} / { printf "%s%s", sep, $0; sep = " | " }'; }
for dir in "${modules[@]}"; do files "$dir"; done | grep -E '^(AGENTS\.md|docs/.+\.md)$' | grep -v '^docs/decisions/' | sort -u | while IFS= read -r doc; do
	echo
	echo "### $doc"
	for dir in "${modules[@]}"; do
		line=$(headings "$dir" "$doc")
		[[ -n $line ]] && echo "- $(basename "$dir"): $line"
	done
done

echo
echo "## Module record and commands"
for dir in "${modules[@]}"; do
	made=$(sources "$dir" | while read -r file; do show "$dir" "$file" | grep -h 'NewModule(' | sed 's/^[[:space:]]*//'; done)
	fields=$(sources "$dir" | while read -r file; do show "$dir" "$file" | grep -oE '(function[[:space:]]+)?(ns\.)?module\.[A-Za-z_]+[[:space:]]*(=[^=]|\()' |
		sed -E 's/^(function[[:space:]]+)?(ns\.)?module\.([A-Za-z_]+).*/\3/'; done | sort -u | tr '\n' ' ')
	# A command entry carries its action beside a label, usage or description; a wire table's `action` does not.
	actions=$(sources "$dir" | while read -r file; do show "$dir" "$file" | grep -E 'action = "' | grep -E '(label|usage|description) =' |
		grep -oE 'action = "[^"]*"' | sed -E "s|action = \"([^\"]*)\"|\1 ($file)|"; done | tr '\n' ',' | sed 's/,$//; s/,/, /g')
	echo "- $(basename "$dir"): \`$made\`; fields: ${fields:-none}; commands: ${actions:-none}"
done

echo
echo "## Names"
echo
echo "Defined functions by the case of their last name part, then locals by case (rules.md, Part 2: Blizzard's PascalCase functions, UPPER_CASE constants)."
echo
# Each name once per kind: f for a function, l for a local, with its case: Pascal, camel, lower, UPPER, snake.
names() {
	local file
	sources "$1" | while read -r file; do show "$1" "$file"; done | awk '
		function form(name) {
			if (name ~ /^[A-Z][A-Z0-9_]*$/) return "UPPER"
			if (name ~ /_/) return "snake"
			if (name ~ /^[A-Z]/) return "Pascal"
			if (name ~ /[A-Z]/) return "camel"
			return "lower"
		}
		/^[[:space:]]*--/ { next }
		match($0, /function[[:space:]]+[A-Za-z_][A-Za-z0-9_.:]*[[:space:]]*\(/) {
			name = substr($0, RSTART, RLENGTH); sub(/^function[[:space:]]+/, "", name); sub(/[[:space:]]*\($/, "", name)
			n = split(name, part, /[.:]/); print "f", form(part[n]), part[n]
		}
		/^[[:space:]]*local[[:space:]]+[A-Za-z_]/ && !/^[[:space:]]*local[[:space:]]+function/ {
			line = $0; sub(/^[[:space:]]*local[[:space:]]+/, "", line); sub(/[[:space:]]*=.*/, "", line)
			n = split(line, part, /[[:space:]]*,[[:space:]]*/)
			for (i = 1; i <= n; i++) if (part[i] ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && part[i] != "_") print "l", form(part[i]), part[i]
		}' | sort -u
}
header "Form"
tallies=()
for dir in "${modules[@]}"; do tallies+=("$(names "$dir" | awk '{ n[$1 " " $2]++ } END { for (k in n) print k, n[k] }')"); done
for key in "f Pascal" "f camel" "f lower" "f snake" "f UPPER" "l lower" "l camel" "l Pascal" "l UPPER" "l snake"; do
	cells=()
	for tally in "${tallies[@]}"; do cells+=("$(awk -v key="$key" '$1 " " $2 == key { n = $3 } END { print n + 0 }' <<<"$tally")"); done
	row "$key" "${cells[@]}"
done
echo
echo "Functions not in PascalCase and locals in snake_case, up to $LISTED each, leaving out names the game or the kit fixes:"
echo "event handlers, the module's \`state\` and the addon menu's \`<Addon>_OnAddonCompartment*\` globals."
for dir in "${modules[@]}"; do
	odd=$(names "$dir" | awk -v max="$LISTED" '($1 == "f" && $2 != "Pascal" && $2 != "UPPER" && $3 != "state" && $3 !~ /_OnAddonCompartment/) || ($1 == "l" && $2 == "snake") { key = $1 " " $2; if (++n[key] <= max) list[key] = list[key] " " $3 }
		END { for (k in list) printf "%s:%s; ", k, list[k] }')
	echo "- $(basename "$dir"): ${odd:-none}"
done

echo
echo "## Opening comments"
echo
echo "The first comment line after each Lua file's license and namespace lines, before any other code, or none."
for dir in "${modules[@]}"; do
	echo
	echo "### $(basename "$dir")"
	sources "$dir" | while read -r file; do
		first=$(show "$dir" "$file" | awk 'NR == 1 && /^-- GPL/ { next } /^[[:space:]]*$/ || /^local [A-Za-z_]+(, *[A-Za-z_]+)? = \.\.\./ { next } { if (/^--/) print; exit }')
		echo "- \`$file\`: ${first:-none}"
	done
done

echo
echo "## Specs"
for dir in "${modules[@]}"; do
	specs=$(files "$dir" | grep '^tests/' | while read -r file; do
		if [[ $file == *_spec.lua ]]; then
			printf '%s (top-level describe: %s); ' "$file" "$(show "$dir" "$file" | grep -oE '^describe\("[^"]*"' | sed 's/^describe(//' | tr '\n' ' ' | sed 's/ $//')"
		else
			printf '%s; ' "$file"
		fi
	done)
	echo "- $(basename "$dir"): ${specs:-none}"
done
