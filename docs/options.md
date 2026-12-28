# Options pages

Blizzard's own Settings pages, cut down to what the Gamepad UI can reach.

- The ethos in [rules.md](rules.md), Part 1, outranks this page.
- [rules.md](rules.md), "Options", says how the kit builds a page, and "Gamepad UI" says why a control is banned.

## Options sources

- Code: [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `forever`, commit `c01a87b` (1.60.1.71091).
- `Frame/` is `Interface/AddOns/Blizzard_SettingsDefinitions_Frame/`, `Shared/` is `Blizzard_SettingsDefinitions_Shared/`, `Settings/` is `Blizzard_Settings_Shared/`.
- Words: [Ketho/BlizzardInterfaceResources](https://github.com/Ketho/BlizzardInterfaceResources/tree/forever), `forever`, `Resources/GlobalStrings/enUS.lua` at commit `e230342`.
- Counts cover `Frame/` and `Shared/`: 330 labels, 293 tooltips, 189 dropdown option names, 36 section headers.
- Controls counted: checkbox 163, dropdown 103, child under a parent 94, slider 58, button 12, custom row 12, checkbox with slider 11, checkbox with dropdown 5, key binding 3.
- `Mounts.lua` and `AdvancedOptions.lua` are counted but do not load on Forever.
- Deck: Steam Deck, Gamepad UI, other addons off, 2026-11-26.
- Unproven: no clean Deck pass recorded. Run one on the first page that uses the shape.
- Kit pick: the kit's choice between forms Blizzard mixes.

## Allowed controls

Build every row with `lib:BuildOptions` from one of these, and nothing else.

- `heading`: names a group of rows. Deck: passed (18 checkboxes under 3 headers).
- `checkbox`: on or off. Deck: passed (3 plain, 18 under headers).
- `checkbox` with `under`: matters only while its parent checkbox is on. Deck: passed as a parent initializer (a parent, 4 children). Unproven as built since MINOR 93.
- `choice`: one of 2 to 5 named values. Deck: passed with 2 and 3 stops, unproven with 4 and 5.
- `choice` with `under`: unproven. Blizzard's slider child grays under a dropdown (`Frame/Colorblind.lua:22-34`), never under a checkbox.
- `keybinding`: a key for an action in `Bindings.xml`. Unproven.
- Kit buttons (Commands): an action with no saved value. Unproven: a page with button rows blocked once, passed once.

1. On or off is a `checkbox`. Two named modes, neither "off", is a `choice` (Chat Style, `Frame/Social.lua:165-170`).
2. A `choice` is Blizzard's slider with a name at each stop. It is the kit's one departure. Blizzard's sliders show numbers (`Frame/Controls.lua:135`).
3. Order stops from least to most, left to right (Self Found, Friends).
4. Never add a button row, because `lib:FinishModule` builds buttons from the command table.
5. Add a number slider kind only once a module has a number to set.

## Banned controls

Each Deck result is one run on 2026-11-26 or 27, kept as a summary with no log. Another addon's taint was found in one of those days' sessions.

- Dropdown (`Settings.CreateDropdown`, `Settings.SetupCVarDropdown`). Deck: left and right change it, but once opened it traps the cursor, no option can be picked and the game blocks the addon. Other addons were on, and one was tainting the Options window that day, so it needs a clean retest. The kit's source choice as a dropdown did that, and a slider fixed it (2026-11-26).
- Checkbox with a dropdown (`CreateSettingsCheckboxDropdownInitializer`): the same dropdown. Never tested alone on the Deck.
- A row hidden by state (`AddShownPredicate`). Deck: it blocks the page switch.
- A custom row: added through `Settings.RegisterInitializer`, or built with `Settings.CreateElementInitializer` from the kit's own template. Deck: the d-pad cannot reach it and it renders differently.
  - Only the kit calls `Settings.CreateElementInitializer`, and only for the key binding row.
- Checkbox with a slider (`CreateSettingsCheckboxSliderInitializer`). Deck: blocked once, passed once.
- A canvas page (`Settings.RegisterCanvasLayoutCategory`, `...Subcategory`): the d-pad cannot enter it ("Toolkit page").
- An expandable section (Blizzard's `SettingsExpandableSectionTemplate`), whatever it holds. Deck, 2026-12-12: the d-pad stuck on the checkbox above the first group.
  - 12 more presses of Down never left it (Buffulator 0501feb).
  - Setting up its four groups cost one frame of 117.7 ms.
  - Deck, 2026-12-24, client build 71619, a page with one section holding only text: Blizzard refused `SelectButton` when the d-pad entered the page and on each press of Down, before the section was opened. The other addons were on, and more than 150 presses on their options pages the same morning were not refused.
  - The cause is not known. The taint log holds nothing for a refusal by `EnsureIsSecure`.
- Color swatch, checkbox with a button: not measured. No module needs one.
- Opening a page from module code (`Settings.OpenToCategory`). Use `lib:OpenOptions`.

Return a banned control only after a clean Deck pass, and update this list in the same change.

## Labels

1. Title Case, small words in lower case: "Open Loot Window at Mouse". Blizzard: 317 of 330.
   - Lower-case a, an, and, as, at, by, for, from, in, of, on, or, the, to.
2. Five words at most. Blizzard: 306 of 330 have four or fewer, median three.
3. Name the thing ("Chat Bubbles"), and add a verb only when that is unclear ("Show Move Pad"). Never write a sentence or question, and rename nothing to add a verb.
4. Use no colon and no end punctuation. Blizzard: 0 of 330 have a colon.
5. Say what is on, not what is off, as "Sticky Targeting" does for `deselectOnClick` flipped (`Frame/Controls.lua:45-46`).
6. Use the game's words and Blizzard's global strings ([rules.md](rules.md), "Plain text"), and say a box is "checked", never "ticked".
7. A label reads alone, as search shows it. A child repeats its parent's noun: "Chat Bubbles", "Party Chat Bubbles" (`Frame/Interface.lua:100-108`).
8. Use a label once on a page, never the same as its heading. Blizzard: 0 of 36 headers.
9. A `choice` label reads with each stop as its answer: "Self Cast" with "Auto" (`Frame/Combat.lua:109-116`).
10. A stop name is four words at most, in Title Case. Blizzard: 179 of 189 have four or fewer, and 140 one or two.
11. A key binding's name is a verb phrase in Title Case ("Target Nearest Enemy").

## Headings

1. A noun of one to three words, in Title Case: "Raid Frames" (`Frame/Interface.lua:138`).
2. Use Blizzard's own page or section name where one exists (`COMBAT_LABEL`, `AUDIO_LABEL`).
3. Put nothing a row needs in a heading tooltip. The d-pad may not stop there. Unproven on the Deck. Blizzard: 2 of 36 have one.
4. A section may hold one row (`Shared/Gamepad.lua:144-146`).
5. Give the lead block no heading (`{ place = "lead", rows = { ... } }`).
   - Put in it only what acts on the whole module.
   - Give a page one lead block at most.
   - The kit puts "Character Specific Settings" first in it, or alone in it where the module has none. Blizzard's Keybindings page opens with its own (`Frame/Keybindings.lua:303`).
   - Blizzard's Controls page opens with nine rows under no header (`Frame/Controls.lua:45-98`). 8 of its 18 Forever pages have none.
6. Give a pick-several list its own section, straight after its switch's section.
   - A pick-several list is checkboxes of one kind under one switch.
   - Split it off when it outnumbers its section's other rows.
   - Split a long list by kind, one plain heading each, the sections one after another (Buffulator's 16 thanks emotes).
   - Keep its rows children of that switch.
   - Never use a dropdown for it (Banned controls). Blizzard does (`Frame/Nameplates.lua:548`).

## Tooltips

Blizzard shows the label, the tooltip text, then one line per described option (`Settings/Blizzard_Settings.lua:289-298`, `:416-461`). Never repeat the label.

Counts are of Blizzard's 568 `OPTION_TOOLTIP_*` strings in `tests/globalstrings.lua`, unless a line says its pages.

1. Every `checkbox` has a tooltip (Blizzard: 138 of 148 on its pages). A `choice` has a tooltip, or a description on every stop (`Frame/Social.lua:163-183`).
2. Find Blizzard's tooltip for the nearest setting first.
   - Search `tests/globalstrings.lua` for the setting's noun or verb.
   - Copy its opening, its verb form and its order, not its words.
   - Name the string you copied in the pull request.
3. With none near, say what the setting does, verb first.
   - Write a checkbox as an order: "Display", "Use" or "Only show", and "Automatically" for what happens with no key press. On Blizzard's pages "Show" and "Display" open 30 tooltips, "Shows" and "Displays" 15.
   - Open a `choice` with "Choose", "Controls" or "Adjusts". On Blizzard's pages they open 20, 19 and 20 tooltips.
   - Write each stop as the whole of what it does, not what it adds to the one before: "Display names for all NPCs".
   - Open the stop that turns it off with "Do not", as Blizzard does.
   - Write "Allows you to" where the setting only permits something.
   - Say what an Enable row's addon does, never "Turns it on or off".
   - Keep a sentence to 20 words. 94 in 100 of Blizzard's tooltips fit.
4. Open with a condition only where the nearest Blizzard tooltip does.
   - "Check this" and "Check to" 15, "When" 14, "If" 8.
5. Write one or two sentences, and three at most. Of Blizzard's 568, 555 are one or two.
   - Use the second for a consequence: "Disabling this can sometimes improve performance." Blizzard opens it "Disabling this" 11 times.
6. Keep it to 180 characters, and to 120 where that says it all. Of Blizzard's 568, 549 fit 180 and 515 fit 120.
7. Start with a capital. End with a period (Blizzard: 459).
8. Put another setting's label in double quotes (Blizzard: 21).
   - `OPTION_TOOLTIP_AUTO_LOOT_ALT_KEY`: Use the "ALT" key to Loot when "Auto Loot" is checked, and to Auto Loot when it is not.
   - Quote a modifier key the same way.
   - Write a key binding's name plain ("the Loot Key").
   - Name another setting by Blizzard's own label.
9. Say "you" and "your" (Blizzard: 162).
10. Never state the default.
11. Stop descriptions on one row share one shape (`Frame/Controls.lua:161-164`). Every stop has one or none does.
12. Make a `choice`'s label and stop names enough on their own, because its row shows no tooltip while the d-pad is on it (Steam Deck, 2026-12-23).
   - The d-pad selects the row and runs the row's enter script (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua:697`, `:747-751`). `Settings.CreateSlider` puts the tooltip on the row's name and on the slider, never on the row (`Settings/Blizzard_SettingControls.lua:326-328`, `:366`, `:749-758`). A mouse shows it.
   - Blizzard's own rows made by that call have the same gap. Not yet looked at on the Deck. View Distance and its neighbors use another template, which sets it on the row (`Shared/Graphics.lua:366-368`).
13. Give a `checkbox` `lines`, a list of `{ label, description }`, to show text the game prints for the thing it turns on, such as an emote's chat line.
   - The kit sets them as it sets a `choice`'s stops, each a blank line below the last with its name in white.
   - Use only the game's own text and names in them. The word rules do not check them.

## Notes

The kit adds a row's `note` as the tooltip's last line, a blank line under the rest and in green, as Blizzard adds its own (`Settings/Blizzard_Settings.lua:490-493`). While chat is unavailable, a row it decides says why in red under that.

1. Use a note only for one of three things:
   - a cost: "This will affect performance." (`Shared/Audio.lua:610`)
   - a limit or a need (`Frame/Combat.lua:178`)
   - another place to set the same thing (`Frame/ActionBars.lua:102`)
2. Put anything else in the tooltip's second sentence.
3. Never say the tooltip again in other words.
4. One sentence, 120 characters at most, one note for a row.
5. A note true of several rows goes on each, from one string.
6. A `keybinding` row takes no note. It shows no tooltip.
7. Quote another setting's name as a tooltip does (Tooltips 8).

## Dependent settings

1. A setting that matters only while a checkbox is on is its child, with `under`. It stays on the page.
   - While the parent is off Blizzard grays the child and takes it out of gamepad navigation (`Settings/Blizzard_SettingControls.lua:309-319`, `:356`).
2. Put children straight after their parent, one level deep. Blizzard nests no deeper. The Enable checkbox is no level.
   - A key binding may sit between a switch and its children.
   - A child sits in its parent's section, or in a pick-several section of its own (Headings).
3. Replace a switch and its level choice with one choice.
   - Make its first stop the off state, named "None". Blizzard names it so 13 times.
   - Levels are steps of one thing. Keep a switch over any other choice as parent and child.
   - Move the two saved values to the one in a migration.
4. Never hide a row by state (Banned controls). Blizzard does (`Shared/Gamepad.lua:70-73`).
5. Leave out a row this client or character can never use (`Frame/Controls.lua:104`).
6. A need outside the page (a game setting, a profession) goes in the note, by Blizzard's label.
7. A `checkbox` or a `choice` can be a child. The kit indents it and grays it by a modify predicate.
   - A child of the addon's own Enable checkbox (key `enabled`) grays and is not indented, because that checkbox is the addon's own switch and not one of its options. Blizzard grays a row that is no child on its Audio page (`Shared/Audio.lua:277-287`) and indents under Enable Pings (`Frame/PingSystem.lua:17-60`). Kit pick, 2026-12-23.
   - A child grays with its parent's parent too.
   - It sets no parent initializer. A child keeps the full-size font, and Options search lists it without its parent (decision 0100).

## Order and grouping

1. Give each section its `place`, and the kit sorts them ([rules.md](rules.md), "Options").
2. In a section the feature's switch is first, then its key binding, then its children, then its choices (`Frame/Controls.lua:72-98`).
3. Most used first. Rows on one subject sit together.
4. Put a key binding straight after its feature's switch (`Frame/Controls.lua:83-95`).
   - With no switch, put it first in its section.
   - Put a key for the whole module in the lead block.
   - Add no Keybindings section. Blizzard has none outside its Keybindings page.
   - Unproven on the Deck. Every module with a key reaches it.
5. Offer a press-to-act action two ways, its key binding row and a Commands row "<Action> Macro" (Make).
   - It makes a one-line `/click` macro for bars and radials. Unproven on the Deck until one runs from a gamepad bar slot without taint.
   - Leave the macro row out for a button that runs macro text, as Tackletron's does. A macro cannot `/click` one (seen, Mac, 2026-12-03).
6. Buttons come last (`Frame/Social.lua:274-283`).
7. Add no row for a taste few will change ([rules.md](rules.md), Part 4, "Does one job").
8. Turn off the lines [rules.md](rules.md), "Delivery", names with one checkbox, "Show Chat Alerts" (Blizzard's form is `DISPLAY_SPELL_ALERTS`), on by default in its feature's section.
9. A Blizzard heading may hold the module's own feature where the player would look, as Tackletron's weapon swap under "Combat".

## Defaults

1. Every `checkbox` and `choice` has a default. The Defaults button sets every row back to it (`Settings/Blizzard_SettingsPanel.lua:500-521`).
   - The kit's "Character Specific Settings" has none, so the button leaves it alone.
2. Default to what a player expects from the module just installed. Its one job is on, extras as the game has them.
3. A setting that makes the character speak or emote to other players starts off. Kit pick.

## Toolkit page

- A canvas About page (MINOR 72) came up empty on the Deck and broke the controller ("Interface action failed because of an AddOn", 2026-11-27).
- In working builds the core adds three rows: Working Log (Show), Once-Only Lines (Reset) and Camera (Reset).
- Add no module rows, no Reload UI row and no switch for the working build's log.
- Name the thing on a button row and put the verb on the button ("Export Recipe Sources", "Export"), never a slash command.

## Gamepad

- Call no Settings API from module code ([rules.md](rules.md), "Conformance").
- Never change a page's rows while it is open.
- Name an unproven shape as untested in the release notes until its Deck pass is recorded.
- Leave a key binding row as Blizzard builds it. On the Deck (2026-11-28) it takes any pad button as the key, B included. No pad press cancels or unbinds.
  - The d-pad reaches it and leaves it inside a page's sections (Tackletron 94c32b6, Deck, 2026-12-12). A fight after closing the page logged no blocked action.
  - Not tested there: a pad button bound on the row, and a key bound on the Mac.
  - Every pad button is a key to the listener (`Settings/Blizzard_Keybindings.lua:7-9`). Only Escape stops it (`:89-92`). A right click unbinds (`:434-443`).
  - Use the module's macro row there, and undo a stray bind with the trackpad.
- A key binding belongs to the device its key is on.
  - A row has two slots. Either slot takes a keyboard key, a mouse button or a pad button (`Blizzard_Settings_Shared/Blizzard_Keybindings.lua:3-8`, `:76`).
  - Bindings save for the account unless Character Specific Keybindings is on (`Blizzard_SettingsDefinitions_Frame/Keybindings.lua:295-303`). A key set on one device is there on the other.
  - Read the key for the device in use. Ask `IsBindingForGamePad(key)` of each key (`Blizzard_ActionBar/Shared/ActionButton.lua:507`).
  - A key for the other device never takes this device's default.

## Validating a page

Do all four before a release and after any change to the page's rows.

Text:

- [ ] `scripts/check` passes.
- [ ] Each label, tooltip and note meets the rules "Checks" leaves to review.
- [ ] Every Blizzard term is looked up in the global strings, not recalled.

Mouse and keyboard:

- [ ] The page opens from the AddOns list and the slash command.
- [ ] Each tooltip shows on hover: label, sentence, stop lines, note.
- [ ] Each checkbox and choice takes effect at once.
- [ ] A parent off grays each child, and on brings them back.
- [ ] Defaults sets every row back, and the module follows.
- [ ] "Character Specific Settings" on for the first time changes no row. After a change, off shows the account's settings at once, and on again shows the character's.
- [ ] Settings search finds each row by its label.
- [ ] No stop name or label is cut off.

Gamepad (Steam Deck, Gamepad UI, other addons off, after a reload):

- [ ] Open the page, switch to another page and back.
- [ ] D-pad down stops on every row in order, to the last Commands button, skipping only grayed children.
- [ ] A toggles each checkbox, left and right step each choice, and each button runs.
- [ ] Each tooltip shows while the d-pad is on its row, except a `choice`'s (Tooltips 12).
- [ ] A key binding row can be reached and set.
- [ ] With only a keyboard key bound, the controller's default still acts. With only a pad button bound, the keyboard's default still acts.
- [ ] Afterwards a Blizzard page still navigates.

Working log (after the Deck pass):

- [ ] No blocked-action line ("Interface action failed because of an AddOn", `ADDON_ACTION_FORBIDDEN`) from opening Options to the end.
- [ ] No Lua error.
- [ ] The log is kept with the release as the record.

## Checks

`tests/conformance.lua` checks these numbered rules from above on every module's options page, naming the rule and each row that breaks it.

- Labels 2, 4 (end punctuation), 6 ("tick", "ticked", "untick"), 8, 10.
- Headings 1, for a heading the module writes.
- Tooltips 1, 5, 6, 7, 10 (the word "default", in a note too), 11.
- A tooltip does not start with its own label.
- Notes 4 (one sentence, 120 characters) and 6 (none on a `keybinding` row).
- Dependent settings 2: a child follows its parent, or its whole section is that parent's.
- Defaults 1: every `checkbox` and `choice` has one.
- Allowed controls: a `choice` has 2 to 5 stops. The row kind `button` fails.
- Banned controls, as calls in a module's files: `AddShownPredicate`, `Settings.RegisterInitializer`, `Settings.RegisterCanvasLayoutCategory`, `Settings.RegisterCanvasLayoutSubcategory`, `CreateSettingsCheckboxSliderInitializer`, `CreateSettingsCheckboxDropdownInitializer`, `CreateSettingsExpandableSectionInitializer`, `CreateSettingsButtonInitializer`, `CreateKeybindingEntryInitializer`, `SetParentInitializer`.
- The text rules skip a section whose heading is not in the locale file, such as a working build's test page in `Troubleshooting.lua`.

Left to review: the verb form, stops from least to most, shared stop shapes, a note that repeats its tooltip, a label that reads by itself.

## Kit gaps

- A `choice` writes its default into saved data only once changed, so modules repeat it where they read it (Sparklescope 6000 `Finds.lua:11`, Buffulator `Settings.lua:9-13`).
- Every module page ends in the kit's button rows, and four hold key binding rows. The button rows are unproven (Allowed controls).
- The kit's Commands heading holds tooltip text. Not tested, whether the tooltip shows with the d-pad on one.
- Conformance cannot tell working-build rows. A release section headed by text that is no locale key escapes the text rules.
