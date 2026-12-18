# 0133. The Mac takes a stamped copy, never a link

- Date: 2026-12-18
- Status: accepted
- Scope: kit, every module
- Kind: process
- Supersedes: 0131

## Context

On the Mac each module was a link from the game's `AddOns` folder to a worktree, or a copy made by hand. The corner build line and the session log read `@project-version@` for every one of them. Only the Deck copy stamped the TOC with its commit, so a Mac log line could not be traced to the code that ran.

## Decision

- One shared copy, `tests/deploy.sh`, takes the target `deck` or `mac`. Each module runs it through `scripts/deploy-deck` and `scripts/deploy-mac`, the skeleton's one-line scripts, which `tools/sync-modules.sh` keeps in every module.
- Both targets run the checks, keep uncommitted work as a snapshot commit, copy only what the game loads and stamp the copied TOC. Only the transport differs: rsync over ssh for the Deck, a local rsync into `JBT_MAC_ADDONS` for the Mac.
- `deploy-mac` refuses to copy over a link.

## Reasons

- The game cannot read git, so the commit has to be written when the build is copied, as the Deck copy already does (rules.md, "Working build").
- A copy through a link writes into the checkout it points at.
- No link removes 0131's risk: CurseForge's Update writes through a link into the checkout (game.md, "Repository and CI").
- One script keeps the stamp, the snapshot and the list of copied files the same on both devices.

## Rejected

- Keeping the links and showing `link` in the corner: the line would read cleanly but name no commit.
- A second Mac script beside the Deck's: two copies of the same steps would drift.

## Versions

- Kit after 0ae0b55 (`tests/deploy.sh`, `skeleton/scripts/deploy-mac`)
- client 1.60.1 (71542)

## Tests

- `tests/deploy_spec.lua`: a Mac copy into a temporary `AddOns` folder stamps the TOC; a linked target is refused.

## Reopen if

- The game gains a way to read a build's commit at run time.
