# 0131. Link a worktree into AddOns, never the main clone

- Date: 2026-12-16
- Status: accepted, tested on the Mac
- Scope: kit, every module
- Kind: process

## Context

Each module's clone was symlinked into the game's `AddOns` folder. An addon manager that updates the addon writes into whatever the link points at.

## Decision

A module links a worktree into `AddOns`, never its main clone. The main clone and its git data stay outside the game folder.

## Reasons

- CurseForge's Update deleted every folder its package ships from the link's target, set most remaining files to mode 777, then replaced the link with a real folder (Mac, 2026-12-16, a throwaway copy of Sparklescope 6000 behind the link).
- A worktree keeps its git data in the main clone, so an update can take only its checkout, which git restores.

## Rejected

- Linking a plain copy. Every change would need copying by hand.

## Versions

- CurseForge on macOS, 2026-12-16
- client 1.60.1 (71427)

## Tests

- On the Mac: Sparklescope 6000's Update against a linked throwaway copy, 59 files before and 37 after, the link replaced by the beta.6 package.

## Reopen if

- CurseForge stops following links, or marks a linked addon as a working copy.
