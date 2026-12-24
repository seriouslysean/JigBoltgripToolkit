#!/usr/bin/env bash
# Starts a new toolkit module from skeleton/: the smallest addon that passes every shared check, with the
# kit embedded, the pre-push hook on and CI calling the shared workflow at this kit's commit.
#   tools/new-module.sh <Addon> "<Title>" <command> "<one sentence on what it does>" <new folder>
#   tools/new-module.sh Tackletron "Tackletron" tackletron "One key to fish." ../Tackletron
set -euo pipefail
[[ $# -eq 5 ]] || {
	echo 'usage: tools/new-module.sh <Addon> "<Title>" <command> "<one sentence>" <new folder>' >&2
	exit 2
}
# The addon's name is its title's letters and digits, so the folder, the TOC and the saved names all follow the title
# and stay valid Lua names. Only the case may differ ("Grab-o-Matic" is GrabOMatic).
letters=$(LC_ALL=C tr -cd "[:alnum:]" <<<"$2")
[[ $1 =~ ^[A-Za-z][A-Za-z0-9]*$ && $(tr '[:upper:]' '[:lower:]' <<<"$1") == $(tr '[:upper:]' '[:lower:]' <<<"$letters") ]] || {
	echo "new-module: <Addon> must be the title's letters and digits, like $letters" >&2
	exit 2
}
kit=$(cd "$(dirname "$0")/.." && pwd)
target=$5
[[ ! -e $target ]] || {
	echo "new-module: $target already exists" >&2
	exit 1
}
# Ace3 at the commit every module embeds (docs/rules.md, "Versions").
ACE3_COMMIT=075bafb435f950f940e10c620510b3bd66ec9695

cp -R "$kit/skeleton" "$target"
cd "$target"
mv __ADDON__.toc "$1.toc"
cat AGENTS.md.head "$kit/tests/agents-opening.md" AGENTS.md.tail >AGENTS.md
rm AGENTS.md.head AGENTS.md.tail
ADDON=$1 TITLE=$2 COMMAND=$3 NOTES=$4 KIT_COMMIT=$(git -C "$kit" rev-parse HEAD) \
	find . -type f -exec perl -pi -e 's/__ADDON__/$ENV{ADDON}/g; s/__TITLE__/$ENV{TITLE}/g;
		s/__COMMAND__/$ENV{COMMAND}/g; s/__NOTES__/$ENV{NOTES}/g; s/__KIT_COMMIT__/$ENV{KIT_COMMIT}/g' {} +

mkdir -p Libs/JigBoltgripToolkit/tests Libs/LibStub Libs/AceLocale-3.0 .githooks
cp "$kit/JigBoltgripToolkit.lua" "$kit/Work.lua" "$kit/Share.lua" Libs/JigBoltgripToolkit/
cp "$kit"/tests/{stubs.lua,conformance.lua,module-check.sh,check-steps.sh,deploy.sh,deploy-deck.sh,agents-opening.md,deprecated.lua,globalstrings.lua,clientapi.lua,listing.lua} Libs/JigBoltgripToolkit/tests/
cp "$kit/tests/LibStub.lua" Libs/LibStub/
cp "$kit/.githooks/pre-push" .githooks/
ace=$(mktemp -d)
git -C "$ace" init -q
git -C "$ace" fetch -q --depth 1 https://github.com/WoWUIDev/Ace3.git "$ACE3_COMMIT"
git -C "$ace" show FETCH_HEAD:AceLocale-3.0/AceLocale-3.0.lua >Libs/AceLocale-3.0/AceLocale-3.0.lua
git -C "$ace" show FETCH_HEAD:LICENSE.txt >Libs/Ace3-LICENSE.txt
rm -rf "$ace"

git init -q
# Not where the machine's git config has a pre-push hook of its own, since the check would run twice (docs/dev.md).
git config --get-regexp '^hook\..*\.event$' '^pre-push$' >/dev/null || git config core.hooksPath .githooks
git add -A
# The index holds the execute bit for the scripts and nothing else, whatever the folder's modes become.
git update-index --chmod=+x scripts/check scripts/deploy-deck scripts/deploy-mac .githooks/pre-push Libs/JigBoltgripToolkit/tests/module-check.sh Libs/JigBoltgripToolkit/tests/deploy.sh Libs/JigBoltgripToolkit/tests/deploy-deck.sh
scripts/check
echo "new-module: $target is ready. Commit it. Creating its GitHub repository needs the maintainer's approval."
echo "new-module: link a worktree into the game's AddOns folder, never this clone; then set git config core.fileMode false in that worktree"
