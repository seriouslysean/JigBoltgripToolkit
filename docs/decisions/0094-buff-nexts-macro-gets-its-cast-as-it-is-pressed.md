# 0094. Buff Next's macro gets its cast as it is pressed

- Date: 2026-11-28
- Status: accepted, checks in game pending
- Scope: Buffulator
- Kind: buffing
- Supersedes: the macro part of 0032

## Context

0032's one-line `/click` macro pressed a secure button that runs macro text, and a press from a bar cast nothing on the Steam Deck. Players outside the group are reached only by `/targetexact` with their name, which only macro text can hold.

## Decision

- Buff Next is one general macro named Buffulator, the module's own name so it is unique in the list, shared by every character, holding one fixed line: `/click BuffulatorMacro`, a plain button.
- Pressed out of combat, that button's code adds the next player's cast below the line with `EditMacro`, and the game runs it on the same press. The cast is taken out on the next frame.
- Buffulator makes the macro once. A macro the player deletes is not made again; Make on the options page brings it back. With general macros full, the error area and chat say so.
- The secure button, its key binding and the tap on the line stay as in 0032 and 0070.

## Reasons

- "If this function is called from within the macro that is edited, the rest of the macro [...] will run the new version" ([warcraft.wiki.gg, EditMacro](https://warcraft.wiki.gg/wiki/API_EditMacro)), and four of five presses on strangers cast on the Steam Deck (the fifth was out of range).
- The macro reads the same on every character and whenever it is opened, and its cast is for the player named at the press.
- It runs from any slot, page or trigger, so the game's bars stay as they are.

## Rejected

- Macro text in the button the macro clicks: macros "may no longer /click buttons that would execute another macro" ([warcraft.wiki.gg, MACRO click](https://warcraft.wiki.gg/wiki/MACRO_click)), and it cast nothing.
- A spell on the nameplate's unit token: nameplate tokens "cannot be targeted by spells" ([warcraft.wiki.gg, UnitToken](https://warcraft.wiki.gg/wiki/UnitToken)), and it cast nothing.
- The cast kept in the macro at all times, rewritten for each player: it works, and reads as a macro for one spell and one player.
- Redirecting the slot's pad button: it must follow pages, triggers, menus and fights, and does nothing for a click or tap on the slot.

## Versions

- Buffulator after `5a3b420`
- client 1.60.1 (71139)

## Tests

- `tests/behavior_spec.lua`, "Buff Next macro" and "Buff Next macro made by itself".
- Deck: strangers cast (build 67b0c4a). Buffulator `docs/client-notes.md` check 17 lists what is left.

## Reopen if

- A client update stops an edited macro from running its new text.
