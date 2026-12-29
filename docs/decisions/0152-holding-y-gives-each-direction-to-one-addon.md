# 0152. Holding Y gives each direction to one addon

- Date: 2026-12-26
- Status: accepted, amended 2026-12-29
- Scope: kit, Tackletron, Pocket Posturizer
- Kind: keys and marks

## Context

Tackletron puts the fishing pole on and Pocket Posturizer opens the emote wheel from a held controller button and the d-pad. Both used B. The game clears the target as B is pressed, so a held B lost the player the emote was for, and two addons watched one button.

| Button | What the game does with it | When |
|---|---|---|
| B | Clears the target | On the press |
| Y | Opens the target's menu | On the release |

Read in `Blizzard_GamepadActionBars/MainActionBarFrame.lua` (`SetupNonBindableBack`, `SetupNonBindableInspect`), client build 71619.

## Decision

- Holding Y for half a second gives the d-pad to the addons, and a tap of Y stays the game's.
- Up is Tackletron's fishing pole, and down is Pocket Posturizer's wheel. Left and right are Tackletron's lure and food while the pole is on.
- Holding B with the pole on still puts the weapons back.
- The kit holds Y for every addon, and an addon offers a direction only while its action can run (`SetPadChoice`, MINOR 164).
- One hold does one thing. Any direction pressed after it in the same hold does nothing.
- Y stays the game's in a fight, in a gamepad menu, with a trigger or a shoulder button held, on a pet or stance bar, beside ConsolePort, and where the player bound the button to an addon's own key.

## Amended 2026-12-29: up is free, and a pick is known before it acts

- Tackletron puts the pole on with a hold of B and then up, as it was released. One button then puts the pole on and off, and Y stays the game's with no pole on.
- No addon offers up on Y now. Left and right stay Tackletron's lure and food while the pole is on, and down stays offered to Pocket Posturizer's wheel.
- The kit hears of a pick before the picked button's click acts (MINOR 169). On the Deck (build 71619) left used a lure, whose `/use` opened the bags inside the click, and the hold ended as a menu with no pick.

## Reasons

- The game acts on Y only as it is let go, so a hold can be told from a tap before anything happens, and the target stays.
- The key has to be taken before the press, because the pressed gamepad button keeps its release. Two addons can't both do that for one key.
- A tap goes to the game's own button through a secure click, so the game opens its menu itself.
- A trigger, a shoulder and the pet and stance bars give Y another action (`PageUnit.lua`, `ActionBarModKeyDownStateCheck`), so the kit has Y only while the top bar is the active one.

## Evidence

- Deck, client build 71619, 2026-12-26, a test addon that held Y the same way beside eleven toolkit addons.
  - 2 taps with a target each opened its menu. A tap with no target did nothing.
  - 10 holds of 0.77 s to 3.40 s opened no menu, 2 of them with a target.
  - Down did nothing 3 times before the half second.
  - No action was blocked. The game refused one cursor move on an options page, five seconds after Y was given back, and the next move there worked. The cause is not known.
- The kit's own version is not seen in game yet.

## Rejected

- Hold B: the target is gone before the hold can be told from a tap.
- Bind Y anew once it has been held: the pressed button still gets its release, so the menu would open.
- A hold in each addon: each would have to take the same key first.
- A stick press: awkward to hold, and the game uses both.

## Known gaps

- The game's Y button is not drawn pressed while Y is held.
- A button the client can't read stays the game's, since nothing could tell when it is let go (MINOR 168).
- In a fight there is no hold, since bindings can't change. The wheel then needs its macro on a bar.

## Reopen if

- The game starts to act on Y as it is pressed, or gives the hold a use of its own.
