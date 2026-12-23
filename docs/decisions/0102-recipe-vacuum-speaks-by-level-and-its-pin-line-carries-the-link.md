# 0102. Recipe Vacuum speaks by level, and its pin line carries the link

- Date: 2026-11-28
- Status: accepted, amended by 0109; its two rows are one Chat Alerts slider, with None as its first stop; to measure in game
- Scope: Recipe Vacuum
- Kind: voice

## Context

Four voiced lines, one switch. The window line ("2 recipes seen!") named no window and counted recipes linked in chat while a window was open. A recipe only seen before got its first source with no word of it. A drop whose creature the game hides was announced as "from Unknown". The pin line and the combat line ignored the switch. A pin replaced the one before it, with nothing left to find it again.

## Decision

- Show Chat Alerts turns every voiced line off. Under it, Alert Me About sets how much is said, each level with the ones before it: Sources, Sightings, Everything. A new install starts on Sources; a character from before keeps Sightings.
- One slider, not a checkbox for each kind of source: a vendor, a trainer, a quest and a drop answer the same question, and what differs is how much is known.
- The intake line adds "Sources located: N!" for recipes that had only been seen.
- A window's line names the window. A recipe linked in chat is counted by where it was heard, at Everything only, and another player's profession is its own window. Those counts wait, with no timer, for the player's next transition (a window closing, a new zone, leaving a group) and are said then, one line for each kind.
- A line never says "Unknown": a source with no name is said by its place.
- The pin line ends in the game's own map pin link, so chat keeps each pin and a click sets it again.
- Map Pin opens the map, as the game's own pin links and `/mappin` do. Open Map With Pin, on at first, turns that off: the press sets the pin and the link opens the map.
- The combat line stays, said only when the recipe shown has a pin to refuse.

## Reasons

- The game opens the map when a pin link is clicked (`Blizzard_SharedXML/LinkUtil.lua:219-223`), so opening on a press is its habit.
- A gamepad cannot reach a link in chat, so the button keeps opening the map for it.
- A gamepad cannot rest on a greyed-out button to read its tooltip, so the combat line is the only word it gets (decision 0083).

## Rejected

- A timer for the chat line (first built as one line a minute): it speaks late, away from what caused it, and events are preferred over timers.
- Cutting the combat line, and shortening the pin line: both reviews asked for it by information alone; the lines are the device's voice.
- A line for finds that arrive from a friend: it would speak often in a guild.
- Only a link in chat, with no map: worse on a gamepad in every way.

## Tests

- RecipeVacuum `tests/simulate_spec.lua`: "a drop from a source with no name says the place", "a seen recipe's first source is said as located", and the "seen line" group.
- In game, pending: the link in the module's line is clickable; clicking it leaves the Gamepad UI clean; the slider row on the Deck.

## Reopen if

- Clicking the link taints the Gamepad UI, or players ask for alerts by kind of source.
