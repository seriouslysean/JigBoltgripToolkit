# Decisions

One file per decision across the toolkit and its modules, numbered by date, in the [MADR](https://adr.github.io) shape. A module's decisions go here too, with no `MINOR` change.

- Give each record its date, status, scope, kind, context, decision, cited reasons, rejected options, versions, tests and what would reopen it.
- Say in the context which evidence it rests on, which is seen in game (client build, device and how it was reproduced), Blizzard's source or documentation (the file or URL) or a dated product choice.

## Options pages

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0006 | [Herbs and ore in one row](0006-herbs-and-ore-in-one-row.md) | Sparklescope 6000 | accepted |
| 0027 | [Enable Interact Key is named on each sparkle row](0027-enable-interact-key-is-named-on-each-sparkle-row.md) | Sparklescope 6000 | accepted |
| 0028 | [Toolkit page: no module rows, no reload, no clear, no watch switch](0028-toolkit-page-no-module-rows-no-reload-no-clear-no-watch-swit.md) | all modules | accepted |
| 0029 | [Button rows name the thing, verb on the button](0029-button-rows-name-the-thing-verb-on-the-button.md) | all modules | accepted |
| 0040 | [Every page follows one order](0040-every-page-follows-one-order.md) | all modules | accepted, amended 2026-12-11, Working Build and Links superseded by 0115 |
| 0041 | [Each action gets a key binding and a /click macro](0041-each-action-gets-a-key-binding-and-a-click-macro.md) | all modules | accepted, except a button that runs macro text |
| 0042 | [Labels name the thing](0042-labels-name-the-thing.md) | all modules | accepted |
| 0043 | [A repeating chat line gets an Announce checkbox](0043-a-repeating-chat-line-gets-an-announce-checkbox.md) | all modules | accepted, superseded by 0109 |
| 0062 | [Fishing levels come from Fishing Sources cards, one setting like Recipe Vacuum](0062-fishing-levels-come-from-fishing-sources-cards-one-setting-l.md) | Tackletron | superseded by 0063 |
| 0107 | [Sharing waits while chat is unavailable](0107-sharing-waits-while-chat-is-unavailable.md) | all sharing modules | accepted, its Share My Finds row superseded by 0126 |
| 0126 | [Finds are always shared, and the level sets what shows](0126-finds-are-always-shared-and-the-level-sets-what-shows.md) | Recipe Vacuum | accepted, not checked in game; its scope narrowed by 0140 |
| 0115 | [A module's page holds no Links, development commands or help row](0115-a-modules-page-holds-no-links-development-commands-or-help-row.md) | all modules | accepted, not checked in game |

## Gamepad and taint

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0030 | [Canvas pages stay banned, measured](0030-canvas-pages-stay-banned-measured.md) | all modules | accepted |
| 0031 | [StaticPopup_Show is banned](0031-staticpopup-show-is-banned.md) | all modules | accepted |
| 0039 | [No chat link that opens Settings](0039-no-chat-link-that-opens-settings.md) | all modules | accepted |
| 0044 | [The copy window opens unfocused on the gamepad](0044-the-copy-window-opens-unfocused-on-the-gamepad.md) | all modules | accepted |
| 0065 | [Errors and blocks are logged once, blamed from the stack](0065-errors-and-blocks-are-logged-once-blamed-from-the-stack.md) | all modules | accepted, which module an error belongs to amended by 0135 |
| 0068 | [Opening the world map is tested, not assumed to taint](0068-opening-the-world-map-is-tested-not-assumed-tainting.md) | all modules | accepted |
| 0075 | [Key binding rows carry no search tag of ours](0075-keybinding-rows-carry-no-search-tag-of-ours.md) | all modules | accepted; not the cause |
| 0100 | [Our rows leave nothing that Options search reads unprotected](0100-our-rows-leave-nothing-search-reads-unprotected.md) | all modules | accepted, checks in game pending |
| 0077 | [The panel steps aside while the map holds the profession window's slot](0077-the-panel-steps-aside-while-the-map-holds-the-profession-window-slot.md) | Recipe Vacuum | accepted, test pending |
| 0083 | [Protected controls grey out in combat](0083-protected-controls-grey-out-in-combat.md) | all modules | accepted, Buffulator exception 0134 |
| 0152 | [Holding Y gives each direction to one addon](0152-holding-y-gives-each-direction-to-one-addon.md) | kit, Tackletron, Pocket Posturizer | accepted, amended 2026-12-29, its riskiest part seen in game |

## Data

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0004 | [Known recipes count as met](0004-known-recipes-count-as-met.md) | Recipe Vacuum | accepted |
| 0020 | [Difficulty re-read stays uncapped](0020-difficulty-re-read-stays-uncapped.md) | Recipe Vacuum | accepted |
| 0021 | [Built-in data: self found first, with named exceptions](0021-built-in-data-self-found-first-with-named-exceptions.md) | all modules | accepted, amended 2026-12-13 and 2026-12-16 |
| 0022 | [Sparklescope ships a chest list on for everyone](0022-sparklescope-ships-a-chest-list-on-for-everyone.md) | Sparklescope 6000 | accepted |
| 0023 | [Quest loot teaches no chest](0023-quest-loot-teaches-no-chest.md) | Sparklescope 6000 | accepted |
| 0024 | [No sharing safeguard for chests](0024-no-sharing-safeguard-for-chests.md) | Sparklescope 6000 | superseded by 0140 |
| 0056 | [Lures and Fishing food come from the client's data, by ID](0056-lures-and-fishing-food-come-from-the-client-s-data-by-id.md) | Tackletron | accepted |
| 0061 | [Zone fishing facts are kept, never guessed into a level](0061-zone-fishing-facts-are-kept-never-guessed-into-a-level.md) | Tackletron | accepted |
| 0063 | [Zone fishing levels are built in, as hidden logic](0063-zone-fishing-levels-are-built-in-hidden-logic.md) | Tackletron | accepted, its sharing superseded by 0140 |
| 0078 | [Positions on a continent move to the zone under them](0078-positions-on-a-continent-move-to-the-zone-under-them.md) | Recipe Vacuum | accepted, test pending |
| 0090 | [Buffulator saves its options per character](0090-buffulator-saves-its-options-per-character.md) | Buffulator | superseded by 0148 |
| 0139 | [Options save on the account](0139-options-save-on-the-account.md) | every module | accepted, amended by 0144 and 0148 |
| 0144 | [A character can keep its own options](0144-a-character-can-keep-its-own-options.md) | every module that saves its options on the account | accepted, amended by 0148 |
| 0148 | [Every module has Character Specific Settings](0148-every-module-has-character-specific-settings.md) | Buffulator, Grab-o-Matic, Omniadjustor | accepted, not checked in game |

## Performance

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0003 | [A split always advances; no frame of ours over 5 ms](0003-a-split-always-advances-no-frame-of-ours-over-5-ms.md) | all modules | accepted, the 5 ms bar for first opens superseded by the tiers |
| 0089 | [A burst of calls shares one run through the kit](0089-a-burst-of-calls-shares-one-run-through-the-kit.md) | all modules | accepted |
| 0116 | [Each module keeps its own sharing connection, in a file only sharers load](0116-each-module-keeps-its-own-sharing-connection.md) | all sharing modules | accepted, not checked in game |
| 0118 | [A player's build reads memory only at logout](0118-a-players-build-reads-memory-only-at-logout.md) | kit, all modules | superseded by 0135 |
| 0130 | [A working build reads memory every ten minutes outside a fight](0130-a-working-build-reads-memory-every-ten-minutes.md) | kit, all modules | superseded by 0135 |
| 0119 | [An addon's delayed work runs from its own frame](0119-an-addons-delayed-work-runs-from-its-own-frame.md) | kit, all modules | accepted, the kit's change not yet checked in game |
| 0120 | [The Deck keeps each save until it is pulled](0120-the-deck-keeps-each-save-until-it-is-pulled.md) | the kit's tools | accepted |
| 0153 | [The Mac keeps every save](0153-the-mac-keeps-every-save.md) | the kit's tools | accepted |
| 0122 | [A burst of blocks is reported once, and taint is looked for between fights](0122-a-burst-of-blocks-is-reported-once.md) | kit, all modules | accepted, not checked in game |
| 0149 | [Not built: one after-fight queue](0149-not-built-one-after-fight-queue.md) | kit, all modules | not built |
| 0123 | [The share tells a module who reported each find, by account code](0123-the-share-tells-a-module-who-reported-each-find.md) | kit, all sharing modules | superseded by 0140 |
| 0140 | [Only Recipe Vacuum shares, as plain text, and a group hears each answer once](0140-only-recipe-vacuum-shares-as-plain-text.md) | kit, Recipe Vacuum, Sparklescope 6000, Buzzbuckle | accepted, not checked in game |
| 0125 | [A working build watches NPC windows, and every refused interface action](0125-a-working-build-watches-npc-windows-and-every-refusal.md) | kit, all modules | accepted, the window watch superseded by 0135 |

## Scope

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0001 | [Omniadjustor acts with three spells only](0001-autoomniadjustor-acts-with-three-spells-only.md) | Omniadjustor | accepted |
| 0007 | [Buffulator does one job: see, buff, thank](0007-buffulator-does-one-job-see-buff-thank.md) | Buffulator | accepted |
| 0008 | [Buffulator scans anyone nearby from the start](0008-buffulator-scans-anyone-nearby-from-the-start.md) | Buffulator | accepted |
| 0064 | [The fishing-data probe stays a working-build command](0064-the-fishing-data-probe-stays-a-working-build-command.md) | Tackletron | accepted |
| 0133 | [The Mac takes a stamped copy, never a link](0133-the-mac-takes-a-stamped-copy.md) | kit, all modules | accepted |
| 0132 | [Every module ships as its own addon](0132-every-module-ships-as-its-own-addon.md) | kit, all modules | accepted |
| 0154 | [Known recipes at a vendor are Recipe Vacuum's](0154-known-recipes-at-a-vendor-are-recipe-vacuums.md) | Grab-o-Matic, Recipe Vacuum | accepted, not built |
| 0143 | [A look is marked though the character can't wear it](0143-a-look-is-marked-though-the-character-cannot-wear-it.md) | Transmogocle | accepted, seen on the Steam Deck |

## Safety

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0002 | [Omniadjustor never acts on equipment set items; no other gate yet](0002-autoomniadjustor-never-acts-on-equipment-set-items-no-other.md) | Omniadjustor | accepted, "no other gate yet" superseded by 0098 |
| 0036 | [The use key acts only while the marks are on](0036-the-use-key-acts-only-while-the-marks-are-on.md) | Omniadjustor | accepted |
| 0098 | [Disenchant takes epics and item sets only when allowed](0098-disenchant-takes-epics-and-item-sets-only-when-allowed.md) | Omniadjustor | accepted, amended by 0148 |
| 0051 | [Combat with the pole in hand: the weapons go back by themselves, the key is the fallback](0051-combat-with-the-pole-in-hand-the-weapons-go-back-by-themselv.md) | Tackletron | accepted |
| 0087 | [A peer cannot stall, flood or stretch a share](0087-a-peer-cannot-stall-flood-or-stretch-a-share.md) | Recipe Vacuum, Sparklescope 6000 | superseded by 0140 |
| 0142 | [Junk sells as the vendor opens, with no question](0142-junk-sells-with-no-question.md) | Grab-o-Matic | accepted, one sale seen on the Steam Deck |

## Trainers

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0045 | [Trainer learned read: once per trainer, account-wide](0045-trainer-learned-read-once-per-trainer-account-wide.md) | Recipe Vacuum | accepted, the skip not checked in game |
| 0046 | [Not built: a trainer seed list](0046-not-built-a-trainer-seed-list.md) | Recipe Vacuum | not built |
| 0047 | [Not built: trainer groups](0047-not-built-trainer-groups.md) | Recipe Vacuum | not built |

## Panel

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0005 | [Skill-up arrows, not numbers, on Recipe Vacuum rows](0005-skill-up-arrows-not-numbers-on-recipe-vacuum-rows.md) | Recipe Vacuum | accepted |
| 0066 | [Recipe Vacuum's details scroll as one, header included](0066-recipe-vacuum-details-scroll-as-one-header-included.md) | Recipe Vacuum | accepted |
| 0048 | [The key's button is one secure macro button, also the visible one](0048-the-key-s-button-is-one-secure-macro-button-also-the-visible.md) | Tackletron | accepted |
| 0052 | [The leave arrow puts the weapons back, and the addon remembers them](0052-the-leave-arrow-puts-the-weapons-back-and-the-addon-remember.md) | Tackletron | accepted |
| 0053 | [A square for the best lure and one for the best Fishing food](0053-a-square-for-the-best-lure-and-one-for-the-best-fishing-food.md) | Tackletron | accepted |
| 0058 | [Tips are Tackletron's own frames, said once](0058-tips-are-tackletron-s-own-frames-said-once.md) | Tackletron | superseded by 0074 |
| 0060 | [The button sits where the cast bar appears](0060-the-button-sits-where-the-cast-bar-appears.md) | Tackletron | accepted |

## Look

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0025 | [The sparkle is fireflies](0025-the-sparkle-is-fireflies.md) | Sparklescope 6000 | accepted |
| 0054 | [A needed lure is a steady highlight, and the button stays Fishing's icon](0054-a-needed-lure-is-a-steady-highlight-and-the-button-stays-fis.md) | Tackletron | accepted |
| 0069 | [Buffulator's need frame is one line under the portrait](0069-buffulators-need-frame-is-one-line-under-the-portrait.md) | Buffulator | accepted, check in game pending |

## Game settings

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0026 | [No outlines](0026-no-outlines.md) | Sparklescope 6000 | accepted |
| 0050 | [The hook waits for the soft-targeted bobber, on temporary CVars](0050-the-hook-waits-for-the-soft-targeted-bobber-on-temporary-cva.md) | Tackletron | accepted |
| 0059 | [Music, ambience and dialog are lowered while a pole is on](0059-music-ambience-and-dialog-are-lowered-while-a-pole-is-on.md) | Tackletron | accepted |
| 0072 | [Sparklescope never turns on the Interact Key](0072-sparklescope-never-turns-on-the-interact-key.md) | Sparklescope 6000 | superseded by 0114 |
| 0114 | [Sparklescope holds the Interact Key only when asked](0114-sparklescope-holds-the-interact-key-only-when-asked.md) | Sparklescope 6000 | accepted |
| 0127 | [Modules hold a temporary CVar together](0127-modules-hold-a-temporary-cvar-together.md) | kit, all modules | accepted, seen on the Mac with the keyboard, amended 2026-12-23 and 2026-12-24 |

## Buffing

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0010 | [Buff Next casts only on a press](0010-buff-next-casts-only-on-a-press.md) | Buffulator | accepted |
| 0011 | [Buff Next picks the best rank the target can take](0011-buff-next-picks-the-best-rank-the-target-can-take.md) | Buffulator | accepted |
| 0032 | [Buff Next is a secure button, a key binding and a /click macro](0032-buff-next-is-a-secure-button-a-key-binding-and-a-click-macro.md) | Buffulator | accepted, macro superseded by 0094 |
| 0094 | [Buff Next's macro gets its cast as it is pressed](0094-buff-nexts-macro-gets-its-cast-as-it-is-pressed.md) | Buffulator | accepted, checks in game pending, combat limit superseded by 0134 |
| 0134 | [Buff Next casts a sequence in combat](0134-buff-next-casts-a-sequence-in-combat.md) | Buffulator | accepted, check in game pending |
| 0033 | [PvP-flagged strangers are buffed by default, told once](0033-pvp-flagged-strangers-are-buffed-by-default-told-once.md) | Buffulator | accepted, except in a fight (0134) |
| 0070 | [Buffulator's need line casts Buff Next on a tap](0070-buffulators-need-line-casts-buff-next-on-a-tap.md) | Buffulator | accepted, check in game pending |
| 0076 | [Buffulator's buffs go to everyone, each with a switch](0076-buffulator-buffs-go-to-everyone-each-with-a-switch.md) | Buffulator | accepted, except in a fight (0134) |

## Thanks

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0012 | [Thanks emotes are checkboxes, picked at random](0012-thanks-emotes-are-checkboxes-picked-at-random.md) | Buffulator | accepted |
| 0013 | [Thanks delay: Quick 1 to 3 s, Relaxed 3 to 5 s](0013-thanks-delay-quick-1-to-3-s-relaxed-3-to-5-s.md) | Buffulator | accepted, both ranges superseded by 0117 |
| 0097 | [Quick thanks waits 2 to 4 seconds](0097-quick-thanks-waits-2-to-4-seconds.md) | Buffulator | superseded by 0117 |
| 0014 | [Many buffs get one thanks](0014-many-buffs-get-one-thanks.md) | Buffulator | accepted, the same player's restart superseded by 0117 |
| 0117 | [A thanks waits as long as a typed one](0117-a-thanks-waits-as-long-as-a-typed-one.md) | Buffulator | accepted, not checked in game |
| 0015 | [A player is thanked once per buff](0015-a-player-is-thanked-once-per-buff.md) | Buffulator | accepted, superseded by 0121 for group members |
| 0121 | [A group member is thanked once per group](0121-a-group-member-is-thanked-once-per-group.md) | Buffulator | accepted, not checked in game |
| 0034 | [Thanks on by default, /thank alone](0034-thanks-on-by-default-thank-alone.md) | Buffulator | accepted |
| 0035 | [No thanks while away or stealthed](0035-no-thanks-while-away-or-stealthed.md) | Buffulator | accepted |

## Keys and marks

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0016 | [Two keys: marks, then use](0016-two-keys-marks-then-use.md) | Omniadjustor | accepted, the stick presses superseded by 0136 |
| 0017 | [Marks: autocast corners, a color per action](0017-marks-autocast-corners-a-color-per-action.md) | Omniadjustor | accepted, the corners and lights superseded by 0137; the colors stand |
| 0136 | [Holding Alt hands the bags to Omniadjustor](0136-holding-alt-hands-the-bags-to-omniadjustor.md) | Omniadjustor | accepted, not checked in game |
| 0137 | [Omniadjustor's marks glow with Blizzard's spell proc glow](0137-omniadjustors-marks-glow-with-the-spell-proc-glow.md) | Omniadjustor | accepted, not checked in game |
| 0037 | [Overlays are our own frames over Blizzard's buttons](0037-overlays-are-our-own-frames-over-blizzard-s-buttons.md) | Omniadjustor | superseded by 0138 |
| 0138 | [A mark is a texture on Blizzard's button](0138-a-mark-is-a-texture-on-blizzards-button.md) | every module that marks an item button | accepted, bags and loot seen on the Steam Deck |
| 0151 | [A check means the player has it, and gray means it can't be used now](0151-a-check-means-the-player-has-it.md) | every addon | accepted |
| 0049 | [One key setting: the binding; with none bound, Interact fishes, or F when Interact has no key](0049-one-key-setting-the-binding-f-fishes-when-none-is-bound-inte.md) | Tackletron | accepted |

## Chat

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0038 | [A borrowed stick press is told once, with no Announce checkbox](0038-a-borrowed-stick-press-is-told-once-with-no-announce-checkbo.md) | Omniadjustor | accepted, its two lines superseded by 0136 |
| 0057 | [Chat lines are a noise and a report, once where they repeat](0057-chat-lines-are-a-noise-and-a-report-once-where-they-repeat.md) | Tackletron | accepted |
| 0079 | [Sparklescope says a line when it learns an unknown chest](0079-sparklescope-says-a-line-when-it-learns-an-unknown-chest.md) | Sparklescope 6000 | accepted |
| 0080 | [Buffulator offers a buff again in its last two minutes](0080-buffulator-offers-a-buff-again-in-its-last-two-minutes.md) | Buffulator | accepted |
| 0092 | [Buffulator sends a failed player to the back of the line](0092-buffulator-sends-a-failed-player-to-the-back-of-the-line.md) | Buffulator | accepted |
| 0095 | [Buffulator gives each player one blessing, by class](0095-buffulator-gives-each-player-one-blessing-by-class.md) | Buffulator | accepted, checks in game pending |
| 0096 | [Buffulator's line goes you, your group, your target, strangers](0096-buffulators-line-goes-you-group-target-strangers.md) | Buffulator | accepted, its order superseded by 0124 |
| 0124 | [Buffulator holds a name, and puts your group before strangers](0124-buffulator-holds-a-name-and-puts-your-group-before-strangers.md) | Buffulator | accepted |
| 0084 | [Devices speak in the terms of their work](0084-devices-speak-in-the-terms-of-their-work.md) | all modules | accepted |
| 0091 | [Plain notices are grey and dry, in the game's own words](0091-plain-notices-are-grey-and-dry-in-the-game-s-own-words.md) | all modules | accepted, amended by 0146 |
| 0093 | [A monitoring line is one fuller diagnostic sentence](0093-a-monitoring-line-is-one-fuller-diagnostic-sentence.md) | all modules | accepted |
| 0108 | [A voiced line may ask for a setting](0108-a-voiced-line-may-ask-for-a-setting.md) | all modules | superseded by 0141 |
| 0141 | [A device speaks only of the world](0141-a-device-speaks-only-of-the-world.md) | all modules | accepted, where its notice goes amended by 0146 |
| 0146 | [The game's side ends the device's line in parentheses](0146-the-game-s-side-ends-the-device-s-line-in-parentheses.md) | all modules | accepted, not checked in game |
| 0147 | [A beta's log keeps what an addon says](0147-a-beta-s-log-keeps-what-an-addon-says.md) | kit, every module | accepted, not checked in game |
| 0150 | [A working build takes pictures itself](0150-a-working-build-takes-pictures-itself.md) | kit, every module's working build | accepted, amended 2026-12-26 |
| 0109 | [A required line always speaks](0109-a-required-line-always-speaks.md) | all modules | accepted, each line's kind not yet settled |
| 0110 | [A plain notice names its addon inside the sentence](0110-a-plain-notice-names-its-addon-inside-the-sentence.md) | all modules | accepted |

## Name

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0009 | [The module is named Buffulator](0009-the-module-is-named-buffulator.md) | Buffulator | accepted |
| 0018 | [The module is named Auto-Omniadjustor](0018-the-module-is-named-auto-omniadjustor.md) | Omniadjustor | superseded by 0088 |
| 0088 | [The module is named Omniadjustor](0088-the-module-is-named-omniadjustor.md) | Omniadjustor | accepted |

## Fishing gear

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0055 | [One lure per escape, and Use Lures steps Always, Auto, Never](0055-one-lure-per-escape-and-use-lures-steps-always-auto-never.md) | Tackletron | accepted, amended 2026-12-28 |

## Working build

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0067 | [Working-build log lines are logfmt](0067-working-build-log-lines-are-logfmt.md) | all modules | accepted, how a line is written and the event counts' timing superseded by 0135 |
| 0145 | [The corner shows one code for every build](0145-the-corner-shows-one-code-for-every-build.md) | kit, every module's working build | accepted, not checked in game |

## Layout

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0073 | [Recipe Vacuum keeps its details split over the overview's line](0073-recipe-vacuum-keeps-its-details-split-over-the-overviews-line.md) | Recipe Vacuum | not built |

## Process

| No. | Decision | Scope | Status |
|---|---|---|---|
| 0071 | [Rules from repeated corrections](0071-rules-from-the-owners-corrections.md) | all modules | accepted |
| 0074 | [No tutorial tips; modules log only through Trace](0074-no-tutorial-tips-and-modules-log-only-through-trace.md) | all modules | accepted, `Trace` superseded by 0135 |
| 0081 | [Write in one imperative voice](0081-write-in-one-imperative-voice.md) | all modules | accepted |
| 0082 | [Checks run on PUC Lua 5.1](0082-checks-run-on-puc-lua-5-1.md) | all modules | accepted |
| 0085 | [Each client update is audited by one script](0085-each-client-update-is-audited-by-one-script.md) | all modules | accepted |
| 0086 | [Nothing names another addon as a source](0086-nothing-names-another-addon-as-a-source.md) | all modules | accepted |
| 0099 | [A module releases from a tag](0099-a-module-releases-from-a-tag.md) | all modules | accepted |
| 0101 | [A tester build logs only what is listed, and no names](0101-a-tester-build-logs-only-what-is-listed-and-no-names.md) | all modules | accepted, the lists, the stamp, held zones and repaired saves superseded by 0135; no names stands |
| 0135 | [One build, three log levels, from the version](0135-three-log-levels-from-the-version.md) | all modules | accepted, not checked in game |
| 0128 | [Help the player use what they earn by playing](0128-help-the-player-use-what-they-earn-by-playing.md) | all modules | accepted, seven modules reviewed |
| 0129 | [Assume the game knows](0129-assume-the-game-knows.md) | all modules | accepted |
| 0131 | [Link a worktree into AddOns, never the main clone](0131-link-a-worktree-into-addons.md) | kit, all modules | superseded by 0133 |
| 0102 | [Recipe Vacuum speaks by level, and its pin line carries the link](0102-recipe-vacuum-speaks-by-level-and-its-pin-line-carries-the-link.md) | Recipe Vacuum | accepted, amended by 0109, now one Chat Alerts slider |
| 0103 | [Share My Finds is one switch for the account](0103-share-my-finds-is-one-switch-for-the-account.md) | all modules | superseded by 0126 |
| 0104 | [A module may use its own icon in game](0104-a-module-may-use-its-own-icon-in-game.md) | all modules | accepted, checks in game pending |
| 0105 | [The logo and the icon are one frameless sheet](0105-the-logo-and-the-icon-are-one-frameless-sheet.md) | all modules | accepted, Steam Deck pending |
| 0106 | [A key binding belongs to its device](0106-a-key-binding-belongs-to-its-device.md) | all modules | accepted, one module seen on the Steam Deck |
| 0112 | [A module's page tells Jig's story after its short line](0112-the-description-is-jigs-own-account.md) | all modules | accepted, the story in two modules |
| 0113 | [The license is the LICENSE file alone](0113-the-license-is-the-license-file-alone.md) | the kit and all modules | accepted, in the kit |

## Open, not decided

- Sparklescope 6000: the zoom formula and scene camera come only from in-game measurements (decision 0086); the replacement values stay open until a Mac session with the mouse wheel confirms them.
- Buffulator: skip a player after a failed cast, rebuff early, a voiced macro line, the macro on mouse and keyboard, full character macros, a fail-closed stranger macro.
