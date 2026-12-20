# 0112. A module's page tells Jig's story after its short line

- Date: 2026-12-09
- Status: accepted; the story is in two modules (Sparklescope 6000 2b6a651, Recipe Vacuum 8513fd5), the order in one (Recipe Vacuum)
- Scope: all modules
- Kind: the toolkit's own

## Context

A module's page opened with a question about the chore and one sentence naming the module, then Jig's quote. It said what the module does and nothing of who made it or why. Model-written drafts of a story in the device's voice stacked engineering words and lost the character.

## Decision

- A module's page is its README, the only copy: a module has no `docs/using.md`. It runs in one order: the short line, the first two images, Jig's intro and his story in one quote, the summary (the feature list), then the details (settings, where to report), then the toolkit line, Install and License.
- The short line stays as it was, short and to the point: a question about the chore, then one sentence. It alone is the TOC's `Notes` and the project page's summary.
- The story is Jig speaking in the first person: a slice of life. A moment where a chore wasted his time, what he built for it, and what that frees him to do.
- Jig is very smart and would rather smash; each device makes room for more of that.
- The shape is the ethos, not a cadence: one module's sentences are not a template for the next.
- Plain speech. Generic props only: no named place, character, item or machine from the game.
- A story starts from a rough line, which the draft edits. Trade drafts until one is approved. After that, only grammar changes, and nothing is added. The method is the `module-voice` skill, "Jig's story".
- The project page's description is the README's player part, word for word: from the short line to the last line, without the badges, the images and the Install section.
- The voiced chat lines are the device speaking and keep their own rules (rules.md, "Voice").

## Reasons

- A small true-sounding story says what the module is for and who made it in fewer words than a pitch.
- Every draft that began from a word list or another module's cadence was rejected; the two accepted texts grew from rough lines explored in drafts.

## Rejected

- A short README beside a full guide in `docs/using.md`: the feature list and settings then live in two files and on the project page, and drift.
- The story in place of the short line: the addon list and the project page's listing need one short line that says what the module does.
- A fixed beat list (grumble, gag, engineering line, payoff): it made the second module's text a copy of the first's.
