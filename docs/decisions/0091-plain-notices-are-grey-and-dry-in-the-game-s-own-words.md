# 0091. Plain notices are grey and dry, in the game's own words

- Date: 2026-11-28
- Status: accepted
- Scope: all modules
- Kind: chat
- Amended by: 0108

## Context

`lib:Print` printed in the family's teal, the same color as the devices' voiced lines. On the Deck, Buffulator's macro notice ("Buff Next is in your character macros. Put it on any action bar.") read as one more device line, and as written by a machine rather than the game. A player can't tell a fact they need from the device's flavor.

## Decision

- A plain notice (`lib:Print`, and the rows of `lib:PrintBlock`) prints in Blizzard's light grey, `LIGHTGRAY_FONT_COLOR`, after the gear mark. Voiced lines (`lib:Say`) keep the teal and the device's voice.
- A notice reads like the game's own system and settings text, such as `ERR_NOT_IN_COMBAT` ("You can't do that while in combat") or "Bindings saved.". Write it short, dry and in the game's terms, with no device voice. Use a Blizzard global string when one says it.
- Working-build lines stay as they are: `GRAY_FONT_COLOR`, darker, with the `[Debug]` tag.

## Reasons

- Color separates the two kinds of line at a glance, in chat and in a screenshot. Light grey is Blizzard's own (used across its UI, e.g. `Blizzard_FrameXMLUtil/CampaignUtil.lua:27`), matches no chat type, and stays apart from the darker debug grey and its tag.
- The game's own wording is what a player already reads as an instruction. The device voice is for the device's work (decision 0084), not for telling the player where something went. Amended by 0108: a voiced line may ask the player to change a setting.

## Rejected

- One color for everything: the problem as seen on the Deck.
- A chat-type color for notices (system yellow): it would read as the game's own message, not the addon's.
