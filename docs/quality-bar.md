# Quality bar

Check every line before a release. How to meet each is in [standards.md](standards.md).

## Fits the game

- [ ] Every frame, control, icon, font, color and label is Blizzard's own, or is listed as custom with its reason.
- [ ] Nothing native is replaced or restyled.
- [ ] Wording and capitalization follow Blizzard's; labels use the game's own strings where one exists.
- [ ] The options page follows [options.md](options.md): allowed controls only, and its rules for labels, headings, tooltips and notes.
- [ ] Chat lines use none of the game's own chat colors (whisper, emote, system) and change nothing in normal chat.
- [ ] Color is never the only signal, at least while Blizzard's colorblind mode is on.
- [ ] A value copied from Blizzard's source names its file, never a line number; nothing names another addon as a source.
- [ ] Where standing out and matching the game pull apart, it matches the game.

## Every way to play

- [ ] Every feature works with mouse and keyboard and with a gamepad; nothing is reachable only one way.
- [ ] Both were checked in game: mouse and keyboard on a desktop, a gamepad on the Steam Deck.
- [ ] The options page passed options.md, "Validating a page".
- [ ] A panel of ours in or beside a Blizzard gamepad window does what the window's own frames do, seen on a gamepad:
  - [ ] The cursor starts on a sensible button, and again when it enters our frames.
  - [ ] A row is one stop.
  - [ ] Leaving a list and returning lands on the row left.
  - [ ] The right stick scrolls the list in focus and hands back to Blizzard's when the cursor leaves it.
  - [ ] The focus glow matches the window's, and the stick icon shows on the bar being scrolled.
  - [ ] A selects and the d-pad only moves.
  - [ ] B and the hint bar act on our frames as on the window's own; any difference is recorded.
  - [ ] When the focused button disappears, the cursor lands on one still there.
  - [ ] Nothing is set or cleared in combat.
- Blizzard's code for that panel: `Blizzard_GamepadSmartNavigation/SmartNavigation.lua` and `Utility.lua`, `Blizzard_GamepadSharedUtility/FrameControlsManager.lua`, `Blizzard_SharedXMLBase/FocusEffects.lua`.
- A measured account: Recipe Vacuum's `docs/design.md`, "Entering the panel", "Focus glow".

## Does one job

- [ ] A player can say its one purpose in a sentence.
- [ ] Every option, dependency, command and thing on screen can say what needs it.
- [ ] No setting exists for a taste few will change.
- [ ] Nothing makes a Blizzard window busier than it has to be.
- [ ] It stores only what a feature reads.

## Quiet

- [ ] It speaks only when it did something the player wants to know: one line, which can be turned off.
- [ ] The first time it changes something the player did not set, one line says what, once ever.
- [ ] No window opens by itself.
- [ ] Diagnostics go to a log, not to chat.
- [ ] Development commands and traces go once their question is answered; a tagged build runs none.

## Correct and honest

- [ ] Everything is identified by ID; nothing depends on English text.
- [ ] What is not known shows as unknown, under the game's own word. Nothing is guessed.
- [ ] Facts are read only from loaded data. Nothing is saved from data that may be incomplete.
- [ ] Shipped data, saved data and caches each have one home. Shipped data is generated, never hand-edited.
- [ ] Edge cases are checked: several of a thing, the not-yet state, the long name, the other faction, no data.

## Resilient

- [ ] Missing, late or bad data, and a game update, make it slower, never broken.
- [ ] Every loop is bounded; nothing is asked twice of something that will not answer.
- [ ] It decides before acting, and never hides what the game shows the player.
- [ ] Hooks run after Blizzard's code, nothing is stored on Blizzard's frames, and its few globals are listed.

## Fast

- [ ] Speed is measured in the game, not judged from the code; the working build logs its own timings.
- [ ] No frame of ours over its bar, repeated work or one-off (standards.md, "Performance"), in a Deck session that used every feature.
- [ ] `tools/perf-deck` passes. Login (its first 10 s) is measured and reported apart (decision 0003).
- [ ] Every cache has a named reason it refreshes. Per-row and per-redraw work is cached or done only for what is on screen.
- [ ] Ordinary play costs next to nothing.

## Voice

- [ ] Every chat line is in one file and printed by the library: one action, exact facts, no explaining what the addon will do.
- [ ] The lines are modeled on real in-game text and copy none of it.
- [ ] A voiced line has the kit's form (standards.md, "Voice").
- [ ] Settings and tooltips are in Blizzard's wording, not in the voice.

## Proven

- [ ] `luac`, `luacheck` and the offline tests pass, and a stripped release build still compiles.
- [ ] Tests run the addon's real code, and each title says what it asserts.
- [ ] Everything has been seen working in the game. What has not is reported as untested.
- [ ] Before any Deck copy: `scripts/check` and the layout diff pass, and the last frame-time table has no frame of ours over its bar.
- [ ] No new control type goes out without a clean Deck pass.
- [ ] A bug reported twice gets a test at its cause before the next copy (decision 0071).
- [ ] Before a release the code audit ran (`module-review`, "Code audit"), each fix picked its own commit.

## Kept in order

- [ ] A comment says only what the code cannot. History and long reasoning are in `docs/`.
- [ ] No working notes and nothing private are in the repository.
- [ ] It carries the same library file, license, layout and standards as its sibling addons.

## How it was built

- [ ] The game's own way was researched before designing.
- [ ] Design questions were talked through before anything was built.
- [ ] Small requests got small changes; what was approved was left alone.
- [ ] The tester's part of each test was short: the addon collects its own data.
- [ ] A current, ordered list of what was needed from the tester was kept.
- [ ] Nothing was committed, pushed or released without approval.
