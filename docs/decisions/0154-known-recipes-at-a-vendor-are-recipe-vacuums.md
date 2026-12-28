# 0154. Known recipes at a vendor are Recipe Vacuum's

- Date: 2026-12-28
- Status: accepted, not built
- Scope: Grab-o-Matic, Recipe Vacuum
- Kind: scope

## Context

A check on what the character already knows was built in Grab-o-Matic, because it shows in the vendor's window. It covered recipes, demon grimoires, pets and mounts, and grew a memory for each demon and a chat line of its own. Nothing of it was merged or released.

Seen on the Steam Deck, 2026-12-26 to 2026-12-28, client build 71619, in 30 vendor visits with something to learn:

| Kind | Offered | Known at some visit |
|---|---|---|
| Recipes | 52 | 10 |
| Demon grimoires | 59 | 2 |
| Pets | 4 | 0 |
| Mounts | 4 | 0 |

## Decision

- Grab-o-Matic sells junk, repairs gear and marks the quest reward that sells for the most.
- Recipe Vacuum puts the check of decision 0151 on known recipes in a vendor's list.
- Demon grimoires are on hold, as an addon of their own.
- Pets and mounts get no check.

## Reasons

- Each addon answers one question. "Do I know this recipe?" is Recipe Vacuum's, and "what will this sell for?" is Grab-o-Matic's, though both show at a vendor.
- The game calls a grimoire known only while the demon that learned it is out, so a check there needs a memory that recipes don't.
- No pet or mount seen for sale was one the character had.

## Rejected

- Keep the check in Grab-o-Matic: a player who wants junk sold gets recipes and demons with it.
- One addon that marks everything already known at a vendor: known things other than recipes were too few to carry it.

## Tests

- The check in Grab-o-Matic's test build marked three known recipes at two vendors and none of the others there, by its log, and one of the three in a picture (Steam Deck, 2026-12-28, build 71619).
- Recipe Vacuum's own is not built.

## Reopen if

- Play shows known pets, mounts or class books at vendors often.
- Forever's own vendor window starts to mark known items.
