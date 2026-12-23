# 0142. Junk sells as the vendor opens, with no question

- Date: 2026-12-20
- Status: accepted, one sale seen on the Steam Deck
- Scope: Grab-o-Matic
- Kind: safety

## Context

Blizzard's Sell All Junk asks first and warns that sold junk can't be bought back (`SELL_ALL_JUNK_ITEMS_POPUP`, `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`). The addon exists to take that step away. On one realm, 15 of 347 gray items with auction listings (4%) were listed for 1g or more above their vendor price (auction house listings saved 2026-12-20).

## Decision

- Sell the junk through `C_MerchantFrame.SellAllJunkItems` as the window opens, and ask nothing.
- Sell only what Blizzard's own button sells. The game is expected to skip a bag whose Sell Junk is off in its menu.
- Carry the warning in the option's tooltip.
- Leave it on by default, saved for each character.

## Reasons

- A question at each vendor is the press the addon removes.
- The game decides what junk is, so the addon has no list to get wrong.

## Rejected

- Blizzard's question at each visit: it keeps the press.

## Known gaps

- A version older than the save reads the defaults, so it would sell for a character who had turned this off. No save number has changed yet. It becomes real with the first change and a downgrade after it.

## Versions

- Grab-o-Matic `1dd83ea`, not released

## Tests

- Steam Deck, 2026-12-21, client build 71542: one junk item sold from addon code, with no block.
- Not seen in game: a bag with Sell Junk off.

## Reopen if

- A player loses junk they meant to keep.
- The game sells from a bag with Sell Junk off.
