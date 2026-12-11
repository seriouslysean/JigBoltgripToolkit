# Lingo

How the game names a gnomish or goblin device and words its text, and how a toolkit module does the same.

- Read this before naming a module, a feature or a setting, and before drafting a voiced line.
- The rules for a voiced line are in [rules.md](rules.md), "Voice". This file is its reference.
- The owner chooses every name and every player-facing line. This file gives the shapes, not the words.

## Sources

- Names and texts are from the client's own tables, read by script: wago.tools db2 for Forever 1.60.1.71346 (`SkillLine`, `SkillLineAbility`, `SpellName`, `Spell`, `ItemSparse`, `ItemEffect`).
- The set is 488 items. It holds what Engineering makes, the item classes Parts, Explosives and Devices, and engineering-flavored items outside the profession.
- Retail examples are from build 12.1.7.71368 and are marked retail. A Forever player does not meet them.
- A name in the tables is not proof a Forever player meets the item.

## What may be copied here

Read 2026-12-11. No source grants or forbids this use outright.

- Blizzard owns the game's names and text (Blizzard End User License Agreement, revised 2024-03-21, section 2).
- Blizzard's add-on policy says nothing on game text in an add-on's repository (UI Add-On Development Policy).
- Blizzard's Legal FAQ allows its text on a fan site "within certain limits", for noncommercial use.
- Keep names and single terms. They identify the thing they name.
- Quote one sentence at most. Quote only to show a shape.
- Never add a quest's text, an NPC's dialogue or a list of flavor texts.
- The game's names and quoted lines here are Blizzard's. The kit's license does not cover them.

## How the game names a device

A name is two or three words (403 of 488). It has up to five slots, in this order.

| Slot | What fills it | Examples |
|---|---|---|
| Maker | A possessive. A person, a trade or a firm | Zorbin's Ultra-Shrinker, Kim'Jael's Scope, Craftsman's Monocle, Biznicks 247x128 Accurascope |
| Origin | Gnomish (19 names) or Goblin (22 names) | Gnomish Death Ray, Goblin Jumper Cables |
| Qualifier | Size, grade, metal or a boast | Small Bronze Bomb, Crude Scope, Mithril Tube, Catseye Ultra Goggles |
| Core | A plain noun for what it is, or a coined word | Goggles, Scope, Ray, Recombobulator |
| Model | A number, a code or a mark | Snowmaster 9000, Field Repair Bot 74A, Goblin Jumper Cables XL |

- No name fills all five. Most fill two.
- The core is a plain noun far more often than a coined one. The commonest last words are Goggles, Bomb, Rocket, Scope, Dynamite and Rifle.
- A Gnomish name says what the device does to its target (Shrink Ray, Mind Control Cap, Net-o-Matic Projector).
- A Goblin name is a blunt tool or a blast (Land Mine, Sapper Charge, Mortar, Rocket Fuel).
- Function words come before the core, verb or object first (Harm Prevention Belt, Bomb Dispenser, Water Sinking Device).

### Coined cores

| Shape | Forever | Retail |
|---|---|---|
| -o-Matic, -matic | Net-o-Matic Projector, Divino-matic Rod, Optomatic Deflector, Gyromatic Micro-Adjustor. Sparklematic 5200 is a machine, not an item | Pin-o-Matic, Crackle-o-Matic XL |
| -O-Bot, Bot | Alarm-O-Bot, Field Repair Bot 74A, Reagent Bot | Proximity Alarm-o-Bot 2000 |
| -tron | PX83-Enigmatron | Blingtron |
| -ator, -ulator, -izer | Discombobulator Ray, Minor Recombobulator, Kodo Kombobulator, Gnomish Poultryizer, Seed Hybridizer, Harvester Gyrostabilizer | |
| -scope | Accurascope, Eggscilloscope, Glowing Kaleidoscope | |
| -monitor, -ometer | Mage-tastic Gizmonitor, Krakle's Thermometer | Arcanometer |
| Gyro-, Gizmo, Widget, Sprocket | Gyrochronatom, Gyrofreeze Ice Reflector, Hypercapacitor Gizmo, Thorium Widget | |
| Ultra, Mega, Hyper, Super, Xtreme | Ultra-Flash Shadow Reflector, Zorbin's Mega-Slicer, Hyper-Radiant Flame Reflector, Super Reaper 6000, Spellpower Goggles Xtreme | |
| Firm spellings | EZ-Thro, SAF-T, Tru-Trigger, EZ-Splode, Ultrasafe (31 names carry EZ-Thro or SAF-T) | |

- A coined core joins a real word to the ending (Poultry-izer, Accura-scope, Egg-scilloscope).
- A hyphen sets off a joining "o" or a prefix (Net-o-Matic, Ultra-Shrinker). A fused word takes none (Optomatic, Gyrochronatom).

### Model marks

- A round number after the name: 900, 3000, 5200, 6000, 9000 (Draco-Incarcinatrix 900, Treasure Trowel 3000, Snowmaster 9000).
- A size mark: XL, Mk XVII, Mod A, Plus.
- A code before or in the name: OOX-17/TN, NG-5, GG12-082, BKP 2700 "Enforcer", Model 4711-FTZ, FC-5000.

## How a module is named

- Say what the device does (decision 0009).
- Promise nothing it does not do (decision 0088).
- Use one word, or two plain ones, with one model mark at most.
- Build a coined name from one real word and one of the game's shapes above.
- Never reuse a real item's name. Check the list at the end of this file.
- In chat the device is "Boltgrip's" and its name. That is the Maker slot.

| Module | Shape | The game's nearest |
|---|---|---|
| Recipe Vacuum | Two plain words, object then tool | Bomb Dispenser, Fish Attractor |
| Tackletron | Real word and -tron | PX83-Enigmatron |
| Buffulator | Real word and -ulator | Recombobulator, Discombobulator |
| Omniadjustor | A boast prefix and a plain core | Gyromatic Micro-Adjustor |
| Sparklescope 6000 | Real word and -scope, with a round number | Accurascope, Super Reaper 6000 |

## How the game words a device's text

From the 184 use and flavor texts of the set that are not a bare recipe line. 108 are one sentence and 57 are two. The middle length is 13 words.

| Shape | Form | One example |
|---|---|---|
| Effect | A verb first, no subject, present tense. Then the number and the time | "Absorbs $s1 Fire damage." |
| Enabler | "Allows" who, "to" do what | "Allows you to look far into the distance." |
| Effect, then the catch | A plain effect sentence. Then a second, dry sentence that admits the fault | "It may not always work and may just root the machine or make it very very angry." |
| Warning | "WARNING:" or "Disclaimer:" and one formal sentence | "Death or Serious Injury may result from use of this device." |
| Trailing doubt | The effect, then a hedge that ends in an ellipsis | "Thats what it usually does anyway....." |
| Boast | One exclaimed claim of the maker's craft | "Only Gnomish Technology could invent a device that affects the entire world!" |
| Firm slogan | A short exclaimed line that puns on the firm's name | "Easy to throw, and SAF-T too!" |
| Dry aside | One flat remark on the item, in quotes on the tooltip | "Might be salvagable...?" (Busted Gizmo) |

- The effect is stated exactly. The humor is in the sentence after it.
- The fault is understated and formal. It never jokes outright.
- A gnomish text hedges and warns. A goblin text shrugs ("but that's what Goblin Engineering is all about!").
- Numbers sit in the effect sentence, never in the catch.

## How a module words its text

| Where | Shape | Rule |
|---|---|---|
| A voiced chat line | The noise, then a report of exclaimed beats with no subject | rules.md, "Voice" |
| A monitoring line | One fuller diagnostic sentence, two beats at most | rules.md, "Voice" |
| A line that changes a setting | Ends on the plain effect | rules.md, "Voice" |
| The short line of a README and the TOC | A question about the chore, then one sentence | decision 0112 |
| Jig's story | First person, plain speech, no named game item | decision 0112 |
| A label or a tooltip | Plain words, no voice | rules.md, "Options" |

- A report is the game's Effect shape. A verb or a state first, the exact fact, an end mark ("Intake complete! 2 recipes from Corporal Bluth!").
- A module's lines take no catch, warning or slogan shape. Voice bars jokes and questions.
- Keep an invented reading as flavor, never with a number.

### Word bank

Draw a new monitoring line from these. The owner still chooses the line.

- Readings from the game are resonance, coherence, pressure, polarity, flux, static, anomaly.
- On-brand readings are vibration, tension, cohesion.
- Device words are aquadynamic, gyromatic, gyrostabilizer, hyperconductive, microfilament, sensors, lens, detector.
- Tackletron has anti-escape countermeasures, scanning life forms, ripples, velocity quotient.
- Recipe Vacuum has flow gauge, collectronic, gizmonitor, triangulated.
- Sparklescope 6000 has hyper-radiant, telescopic lens, spatial lock, residue.
- Buffulator and Omniadjustor have recalibrating, calibrate, supercharge, overcharge, servo-balancers, combobule rating.
- Noises are Recipe Vacuum "whirs and rattles", Sparklescope 6000 "flickers", Tackletron "whirs and clicks", Omniadjustor "clicks and whirs".
- The bank's sources are a Classic 1.12.1 database dump and build 1.60.1.71091's item and spell names. A word there is not proof a Forever player meets it.

## Known gaps

- Item IDs are not listed. Look a name up in `ItemSparse` for the build above.
- A quoted use text names no item. The script did not pair the two.
- NPC names, titles, places and quest titles are not here.
- The shapes were read from the texts by hand. The counts are the script's.
- The copying notes are a reading of the pages named, not legal advice.

## Every device name

The 488 Forever names, to model on and never to reuse.

- A: A Thoroughly Read Copy of "Nat Pagle's Extreme' Anglin."; Accurate Scope; Accurate Slugs; Adaptive Combat Assistant; Advanced Target Dummy; Anarchist's Workbench; Apple Scope; Aquadynamic Fish Attractor; Aquadynamic Fish Lens; Arcane Bomb; Arcanic Systems Manual; Arcanite Dragonling; Arclight Spanner.
- B: BKP 2700 "Enforcer"; BKP 42 "Ultra"; Bent Goggles; Big Bronze Bomb; Big Iron Bomb; Bingles' Cog Inverter; Bingles' Wrench; Biznicks 247x128 Accurascope; Blasting Hackbut; Bloodpetal Zapper; Bloodvine Goggles; Bloodvine Lens; Blue Firework; Blue Mechanostrider; Blue Punch Card; Blue Rocket Cluster; Bright-Eye Goggles; Broken Cog; Bronze Framework; Bronze Tube; Busted Gizmo.
- C: Catseye Ultra Goggles; Centaur Banner Deployment Device; Clanking Cord; Cluster Launcher; Coarse Blasting Powder; Coarse Dynamite; Cog #5; Colossal Parachute; Compact Critter Carrier; Compact Hammer; Compact Harvest Reaper Kit; Copper Modulator; Copper Tube; Core Marksman Rifle; Cracked Skull Mortar; Crafted Heavy Shot; Crafted Light Shot; Crafted Solid Shot; Craftsman's Monocle; Crate of Radioactive Refuse; Crude Scope.
- D: D'Sak's Sacktastic; Dark Iron Bomb; Dark Iron Pulverizer; Dark Iron Rifle; Deadly Blunderbuss; Deadly Scope; Deepdive Helmet; Defender's Grip Stabilizer; Delicate Arcanite Converter; Demolition Explosives; Dense Blasting Powder; Dense Dynamite; Dented Goggles; Dimensional Ripper - Everlook; Dimensional Transporter - Mt. Hyjal; Discombobulator Ray; Distant Communication Device; Divino-matic Rod; Draco-Incarcinatrix 900.
- E: EZ and SAF Field Transporter: Mt. Hyjal; EZ-Splode Blasting Charge; EZ-Thro Bronze Mortar; EZ-Thro Copper Bomb XL; EZ-Thro Dark Bomb; EZ-Thro Field Transporter: Gadgetzan; EZ-Thro Fireproof Fuse; EZ-Thro Grenade; EZ-Thro Magnetic Displacer; EZ-Thro Mana Bomb; EZ-Thro Shell; EZ-Thro Thorium Grenade; EZ-Thro Tru-Trigger; EZ-Thro Wrap; Egan's Blaster; Eggscilloscope; Eggscilloscope Prototype; Elemental Attractor; Emergency Field Cloak; Enchant Bracer - Greater Spellpower; Enchanted Gyrozephyr; Engineer's Cloak; Engineer's Hammer; Engineer's Ink; Engineering Certification; Engineering Exchange Ticket; Engineering Sign; Everlook Delivery Bot; Everlook Pathcarver; Explosive Arrow; Explosive Rocket; Explosive Sheep; Explosive Shell; Explosive Stick of Gann; Extra-Destructive Explosives; Ez-Thro Dynamite; Ez-Thro Dynamite II.
- F: Fahrad's Reloading Repeater; Fantastic Inventions; Farmer Dalson's Shotgun; Field Repair Bot 74A; Finely Crafted Bust; Fire Goggles; Fireproof Orb; Firework Launcher; Fizsprocket's Clipboard; Fizzlefuse's Shopping List; Flame Deflector; Flare Gun; Flash Bomb; Flask of Oil; Flawless Arcanite Rifle; Flight Log; Flimsy Female Gnome Mask; Flimsy Male Gnome Mask; Floppy Goggles; Fluorescent Green Mechanostrider; Flying Tiger Goggles; Force Reactive Disk; Fuel Regulator Blueprints; Fused Wiring.
- G: GG12-082 Cartridge Fuse; Gadgetzan Water Co. Care Package; Gahz'ridian Detector; Gearforge Girdle; Gerenzo's Mechanical Arm; Ghost-o-plasm; Gizmo Girdle; Glowing Kaleidoscope; Gnoam Sprecklesprocket; Gnome Camera Key; Gnome Engineer Membership Card; Gnome Engineer's Renewal Gift; Gnome Prize Box; Gnome Race Ticket; Gnomeregan Amulet; Gnomeregan Archival Data; Gnomeregan Band; Gnomeregan Fallout; Gnomeregan Gumdrop; Gnomish Alarm-O-Bot; Gnomish Army Knife; Gnomish Battle Chicken; Gnomish Cloaking Device; Gnomish Death Ray; Gnomish Floatation Device; Gnomish Goggles; Gnomish Harm Prevention Belt; Gnomish Inventor Boots; Gnomish Mind Control Cap; Gnomish Net-o-Matic Projector; Gnomish Poultryizer; Gnomish Rocket Boots; Gnomish Shrink Ray; Gnomish Tools; Gnomish Turban of Psychic Might; Gnomish Universal Remote; Gnomish Water Sinking Device; Gnomish Zapper; Goblin Bomb Dispenser; Goblin Camera Key; Goblin Construction Helmet; Goblin Degreaser; Goblin Dragon Gun; Goblin Engineer Membership Card; Goblin Engineer's Renewal Gift; Goblin Fishing Pole; Goblin Igniter; Goblin Jumper Cables; Goblin Jumper Cables XL; Goblin Land Mine; Goblin Mining Helmet; Goblin Mortar; Goblin Prize Box; Goblin Race Ticket; Goblin Rocket Boots; Goblin Rocket Fuel; Goblin Rocket Helmet; Goblin Sapper Charge; Goblin Smasher; Goblin Transponder; Goggles of Gem Hunting; Gold Power Core; Golem Fitted Pauldrons; Golem Heart; Golem Isospring; Golem Oil; Golem War Cloak; Gozwin's Mechanic's Log; Green Firework; Green Lens; Green Mechanostrider; Green Rocket Cluster; Green Tinted Goggles; Gyrochronatom; Gyrofreeze Ice Reflector; Gyromatic Micro-Adjustor; Gyromechanic Gear.
- H: Handful of Copper Bolts; Harvester Gyrostabilizer; Harvester Override Signalcaster; Harvester's Pestslayer; Haughty Fellow's Monocle; Heavy Blasting Powder; Heavy Dynamite; Heavy Stock; Hi-Explosive Bomb; Hi-Impact Mithril Slugs; High Potency Radioactive Fallout; High Tinker Mekkatorque's Silver Coin; High Warlord's Pulverizer; Holstered Replica Ironforge Air Rifle; Hoof-Shaped Foot Pedal; Hydraulic Truesilver Strut; Hyper Deluxe Sniper Rifle Mk XVII; Hyper-Radiant Flame Reflector; Hypercapacitor Gizmo.
- I: Ice Deflector; Icy Blue Mechanostrider Mod A; Inlaid Mithril Cylinder; Inlaid Thorium Hammer; Insect Analysis Report; Iron Buckle; Iron Grenade; Iron Strut.
- J: Jon-Jon's Golden Spyglass.
- K: Ka-Boom!; Kim'Jael's Scope; Kodo Kombobulator; Krakle's Thermometer.
- L: Large Blue Rocket; Large Blue Rocket Cluster; Large Copper Bomb; Large Green Rocket; Large Green Rocket Cluster; Large Purple Rocket; Large Purple Rocket Cluster; Large Red Rocket; Large Red Rocket Cluster; Large Seaforium Charge; Large White Rocket; Large White Rocket Cluster; Large Yellow Rocket; Large Yellow Rocket Cluster; Lifelike Mechanical Toad; Lil' Smoky; Lookout's Spyglass; Loot-A-Rang; Lovingly Composed Letter; Lovingly Crafted Boomstick; Lucky Rocket Cluster.
- M: M73 Frag Grenade; Mage-tastic Gizmonitor; Magnetic Scrap; Major Recombobulator; Master Engineer's Goggles; Masterwork Target Dummy; Mechanical Chicken; Mechanical Dragonling; Mechanical Greench; Mechanical Repair Kit; Mechanical Squirrel Box; Mechanical Yeti; Miniature Morphologic Mimic Encabulator; Minor Recombobulator; Miscellaneous Goblin Supplies; Mithril Blunderbuss; Mithril Casing; Mithril Frag Bomb; Mithril Gyro-Shot; Mithril Heavy-bore Rifle; Mithril Mechanical Dragonling; Mithril Tube; Mobile Alarm; Model 4711-FTZ Power Source; Modified Seaforium Booster; Moonsight Rifle.
- N: NG-5 Explosives (Blue); NG-5 Explosives (Red); Narain's Scrying Goggles; Nat Pagle's Extreme Angler FC-5000; Nat Pagle's Extreme Anglin' Boots; Nat Pagle's Guide to Extreme Anglin'; No Slip SAF-T Padding.
- O: OOX-09/HL Distress Beacon; OOX-17/TN Distress Beacon; OOX-22/FE Distress Beacon; Obsidian Golem Shard; Obsidian Power Source; Ogre's Monocle; Optomatic Deflector; Ornate Spyglass.
- P: PX83-Enigmatron; Parachute Cloak; Pet Bombling; Pile of Tarnished Gears; Polished Bronze Safety Goggles; Polished Truesilver Gears; Pop-Up Shrub; Portable Bronze Mortar; Powerful Seaforium Charge; Practice Lock; Premier High Warlord's Pulverizer; Prismatic Punch Card; Projectile Redirectors; Prototype Engine; Prototype Magnet; Prototype Nitro Boosts; Purple Mechanostrider; Purple Rocket Cluster.
- R: Reagent Bot; Red & Blue Mechanostrider; Red Firework; Red Fireworks Rocket; Red Mechanostrider; Red Punch Card; Red Rocket Cluster; Red Streaks Firework; Reloading Assist Armbands; Remote Explosive Charge; Repair Bot; Replica Ironforge Air Rifle; Restabilization Cog; Robo-mechanical Guts; Rock Pulverizer; Rocket Car Parts; Rose Colored Goggles; Rough Blasting Powder; Rough Boomstick; Rough Copper Bomb; Rough Dynamite; Ruined Gyrostabilizer; Ruined Jumper Cables; Ruined Jumper Cables XL; Rumi of Gnomeregan: The Collected Works; Rusted Engineering Parts; Rusty Gadget.
- S: SAF-T Bell; SAF-T Bomb; SAF-T Bronze Bomb; SAF-T Casing; SAF-T Clever Dynamite; SAF-T Copper Bomb; SAF-T Disposable Parachute; SAF-T Dynamite; SAF-T Emergency Ripper: Everlook; SAF-T Jumbo Dynamite; SAF-T Nitro Boosts; SAF-T Tabs; SAF-T Teleport; SAF-T Tube; SAF-T Ultra Precision Scope; Salt Shaker; Sandpaper; Satchel of Bronze Bombs; Satchel of Copper Bombs; Satchel of Dark Iron Bombs; Satchel of Iron Bombs; Scorched Rocket Boots; Scrimshank's Surveying Gear; Scrying Scope; Seaforium Booster; Seaforium Mining Charge; Seed Hybridizer; Servomechanic Sledgehammer; Sewing Machine; Shadow Goggles; Shafety Sheep; Shivsprocket's Shiv; Shrapnel Blaster; Shredder Autosalvage Unit; Shredder Operating Manual - Chapter 1; Shredder Operating Manual - Chapter 2; Shredder Operating Manual - Chapter 3; Shredder Operation Instructions; Shredder Turbocharger; Silver Contact; Silver-plated Shotgun; Small Blue Rocket; Small Bronze Bomb; Small Green Rocket; Small Purple Rocket; Small Red Rocket; Small Seaforium Charge; Small White Rocket; Small Yellow Rocket; Smokey's Explosive Launcher; Snake Burst Firework; Sniper Scope; Snowmaster 9000; Solid Blasting Powder; Solid Dynamite; Somatic Intensifier; Soul Vessel; Sparklematic-Wrapped Box; Speedy Racer Goggles; Spellpower Goggles Xtreme; Spellpower Goggles Xtreme Plus; Standard Issue Flare Gun; Standard Scope; Stealthman 52; Steam Tonk Controller; Steamsaw; Steamwheedle Grips; Stink Bomb Cleaner; Stolen Blasting Powder; Stolen Explosives; Stuckbutton Goggles; Sturdy Female Gnome Mask; Sturdy Male Gnome Mask; Super Reaper 6000 Blueprints; Swift Green Mechanostrider; Swift White Mechanostrider; Swift Yellow Mechanostrider; Swiftfeather Arrow; Swiftstrike Shot.
- T: Tapped Dowsing Widget; Target Dummy; Techbot CPU Shell; Techbot's Memory Core; Telescopic Lens; The Big One; The Lobotomizer; Thermotastic Egg Timer; Thorium Grenade; Thorium Rifle; Thorium Shells; Thorium Tube; Thorium Widget; Tork Wrench; Tranquil Mechanical Yeti; Trapper's Workbench; Treasure Trowel 3000; Tru-Trigger Frag Bomb; Truesilver Transformer; Trusty Wrench.
- U: Ultra-Flash Shadow Reflector; Ultralight Goblin Glider; Ultrasafe Rechargeable Battery; Ultrasafe Transporter: Gadgetzan; Umi's Mechanical Yeti; Undeath Engine; Unloaded Zapper; Unpainted Mechanostrider; Unsanctified Grenade; Unstable Trigger; Untapped Dowsing Widget.
- V: Venture Co. Engineering Plans; Vitreous Focuser; Voice Amplification Modulator.
- W: Waylaid Supplies: Big Iron Bombs; Waylaid Supplies: Compact Harvest Reaper Kits; Waylaid Supplies: Deadly Scopes; Waylaid Supplies: Gnomish Rocket Boots; Waylaid Supplies: Goblin Mortars; Waylaid Supplies: Hi-Explosive Bombs; Waylaid Supplies: Ornate Spyglasses; Waylaid Supplies: Rough Copper Bombs; Waylaid Supplies: Small Bronze Bombs; Waylaid Supplies: Thorium Grenades; Weakness Analyzer; Whimsical Waistwrap; Whirring Bronze Gizmo; White Bone Shredder; White Mechanostrider Mod A; White Punch Card; White Rocket Cluster; Wooden Stock; World Enlarger.
- Y: Yellow Punch Card; Yellow Rocket Cluster.
- Z: Zinfizzlex's Portable Shredder Unit; Zorbin's Mega-Slicer; Zorbin's Ultra-Shrinker.
