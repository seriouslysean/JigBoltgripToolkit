# 0113. The license is the LICENSE file alone

- Date: 2026-12-10
- Status: accepted; in the kit at `MINOR` 127, each module at its next kit update
- Scope: the kit and all modules
- Kind: the toolkit's own

## Context

Each README ended with a License section that added three terms under GPL-3.0 section 7 (7c, 7d, 7e), and every hand-written Lua file opened with a notice line pointing at it (kit `MINOR` 89, recorded in decision 0086). The `LICENSE` file held the plain GPL-3.0 text.

## Decision

- The license is plain GPL-3.0, stated by the `LICENSE` file and the TOC's `X-License` alone.
- The three added terms are dropped.
- A README has no License section. A source file has no license notice line.
- This replaces the `MINOR` 89 line of decision 0086.

## Reasons

- One place says what the license is; a README block and a line in every file said it again.
- GPL-3.0 section 5 already has a modified version carry notice that it was changed, and the license grants no trademark right.

## Rejected

- Moving the three terms to their own file, or into `LICENSE`: it keeps extra terms for no seen need.

## Versions

- Kit `MINOR` 127: the notice line leaves both kit files and the skeleton; conformance no longer asks for it or for the README's License section; `tests/readme-license.md` is deleted.

## Tests

- The kit's `scripts/check`.
