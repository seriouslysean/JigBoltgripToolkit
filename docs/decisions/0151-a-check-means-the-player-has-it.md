# 0151. A check means the player has it, and gray means it can't be used now

- Date: 2026-12-26
- Status: accepted
- Scope: every addon
- Kind: keys and marks

## Context

An addon is to show what the player already knows at a vendor (Recipe Vacuum, decision 0154). A gray item and a check were both possible. The addons already used both looks, and no rule said what each one means.

| Look | Where | Meaning there |
|---|---|---|
| Check | Transmogocle, on an item | The player owns the look |
| Check | Recipe Vacuum, on a row | The player knows the recipe |
| Gray | Recipe Vacuum, a recipe's name | Out of reach for now |
| Gray | Omniadjustor, on an item | The skill or an option refuses it |

## Decision

- Put a check on something the player has.
- Gray out something the player can't use now.
- On an item's icon, use the transmog window's tick (`transmog-icon-tick-small`) in the top right corner, drawn as Transmogocle draws it.
- Add to the game's window and leave its list, its pages and its buttons alone.

## Reasons

- Each look already had one meaning in the addons that draw it. A gray known item would have given gray a second one.
- The game grays an item at a vendor when it is sold out (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`).
- A check is one more texture on the button. It changes nothing the game draws, so nothing has to be put back.

## Rejected

- Hide known items and close up the list: it rebuilds the game's own list, which is fragile.
- Gray known items, as the game does for an heirloom the player owns: fits the vendor window, but not the other addons.
- Block buying a known item: it would take over the game's own button.

## Known gaps

- Recipe Vacuum's rows use the quest tracker's check, which is other art with the same meaning. It sits in a list row and not on an item's icon.
- The game calls a demon's book known only while that demon is out (Steam Deck, 2026-12-26, build 71619), so an unmarked book may still be known.

## Reopen if

- Forever's own vendor window starts to mark known items.
