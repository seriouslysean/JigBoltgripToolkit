# Assets

The steps for a module's logo, in-game icon, page images and translations. The rules are in [rules.md](rules.md), "Repository" and "Translations".

# Logos

- A module's logo is its own ink drawing set on the toolkit's blueprint.
- The blueprint is white lines on a sheet of Prussian blue paper with a hand-drawn grid, clear around the sheet's hand-cut edge.
- The logo is for the project page (CurseForge, GitHub).
- The in-game icon is the same picture, smaller ("In-game icon" below).
- The logo must be decent, not perfect. It need not pass for a game icon.

## What is fixed

- Two colours.
  - The field is Prussian blue `#003153`, the pigment a real blueprint is made of.
  - The lines are near-white `#eef4ff`.
  - The lines measure 12.2:1 against the field (WCAG contrast).
- The grid.
  - It is a tint 31% from field to line.
  - It stops at the drawing's outline, and the field fills the drawing's whole shape, but for an opening the gadget really has (`--open X Y`).
  - Close pen gaps over 6 px (`PEN_GAP`).
  - Its lines are the pen's strokes.
  - It fades below 64 px by design.
- The sheet has no frame. Its edge is the punch's, hand-cut, with a faint shadow just inside it so it reads as paper. Around it the picture is clear.
- Every line is the pen's. The tool draws and thickens nothing, and adds only the faint shadow inside the sheet's edge.
- Tilt is chosen for each drawing.
  - A gadget whose parts have a right way up (a canister that stands upright) keeps the lean it was drawn with.
  - One that is free to lean (a float) takes the lean that reads best, with `--tilt`.
- The grid and the punch are shared parts, `tools/logo/grid.png` and `tools/logo/punch.png`, so every module's logo matches.
  - The grid was lifted once from one ink drawing.
  - The punch is the sheet's shape, cut by hand (white is kept, black is cleared).

## Steps

1. Draw the gadget in black ink, about as large as a palm, with a bold outline. Blank paper is best. Ruled paper works with step 4. One object, posed on a diagonal, reads best in a square.
2. Photograph it straight on, in even light, with nothing dark crossing the drawing.
3. Run the tool. It needs `uv`, which fetches what the script names at its top.

   ```sh
   uv run tools/logo/logo.py photo.jpg out/
   ```

   It writes `out/logo.png` (400 px, the size CurseForge takes), `out/logo-1200.png`, `out/logo-ink.png`, the cleaned drawing, and `out/Icon.tga`, the in-game icon.
4. Clean up only as far as the photo needs. Look at `logo-ink.png` after each change.
   - `--region L T R B` when the page holds more than the drawing (another sketch, a spiral binding, a hand). It is the part of the photo to read, in its pixels.
   - `--ruled` on ruled paper. It removes thin, long, level strokes, so check that no stroke of the drawing went with them.
   - `--erase X0 X1 Y`, once for each stub a ruled line left where the drawing crossed it. It takes only the thin strokes within 6 px of `Y`, from `X0` to `X1`, in pixels of the cleaned drawing. A small mark such as a rivet is kept. A sliver the height of a line is dropped.
5. Turn and crop.
   - Turn the drawing with `--tilt DEG`, clockwise, only where a different lean reads better.
   - Choose the square with `--crop CX CY SIDE`, in pixels of the cleaned and tilted drawing.
   - The default fits the whole drawing with a little room.
   - Size the gadget against the other logos, as the real things compare, rather than filling the square.
   - A small gadget sits small, with grid around it. Measured as the drawing's larger side over the square's side, with 1% of the ink trimmed: Druidic Manalyzer's earring 0.62, Transmogocle's monocle 0.68, Recipe Vacuum's device 0.86.
   - Keep the part that says what the gadget is inside the square.
   - Leave that part room at the sheet's edge. A corner that nearly touches the edge reads as cut (Recipe Vacuum's device was moved left for this).
6. Look at the 400 px logo, and at 64 and 36 px. The outline should still read. Fine hatching turning to a mid-tone is expected. Check that no grid shows inside the gadget, except through an opening named with `--open`. Where it does, its outline is open there.
7. Keep three files in the module's `docs/`, `logo.png`, `logo-1200.png` and `logo-ink.png`. Ship the fourth, `Icon.tga`, as `Art/Icon.tga`. Record the options used in the commit message and under "Built so far", so the logo can be rebuilt.
8. To re-crop or rebuild later, without the photo:

   ```sh
   uv run tools/logo/logo.py docs/logo-ink.png out/ --ink --tilt DEG --crop CX CY SIDE
   ```

## In-game icon

A module may use its own icon in the AddOns list and the addon menu (rules.md, "Repository"). The tool writes it with the logo, as `Icon.tga`. Ship it as `Art/Icon.tga`.

- The icon is the logo, scaled once, evenly, to 128 x 128. It keeps the logo's sheet, edge and shadow. It is an uncompressed 32-bit TGA. One picture makes both.
- No frame, by decision [0105](decisions/0105-the-logo-and-the-icon-are-one-frameless-sheet.md).
- Judge it in the game, beside the game's own icons, in the AddOns list and the addon menu. The client reads a changed picture only after a full restart.
- Conformance checks a module's own `.tga` is 128 x 128, uncompressed, 32-bit and clear at its four corners. How it reads at 20 px is for the eye.

## Built so far

| Module | Options |
|---|---|
| Recipe Vacuum | `--ink --crop 560.5 994.5 1156` on its `docs/logo-ink.png`: the device sits left of centre, so its far corner has room at the sheet's right edge |
| Tackletron | `--ink --tilt -45 --crop 375 520 1447` on its `docs/logo-ink.png`: the float stands upright, centred and a little low, at 80% of the square |
| Sparklescope 6000 | `--ink --crop 655 503 1575` on its `docs/logo-ink.png` (photo built with `--ruled`): the drawing fills 77% of the sheet's width, as Tackletron's float fills its height, and its top margin is 1.62 times its bottom one, so it sits a little low |
| Buzzbuckle | `--ink --crop 640 430 1300` on its `docs/logo-ink.png` (photo built with `--region 285 355 1700 1220 --ruled`): the buckle sits on its strap, which runs off both sides, with the keeper loop inside the square |
| Druidic Manalyzer | `--ink --crop 1797 1101 2138` on its `docs/logo-ink.png`, the drawing with 700 px of white added on every side: the earring lies on a table with its clasp resting on its shadow, the gem at half size low on the sheet |
| Transmogocle | `--ruled --region 120 640 1400 1640 --crop 624 486 1620` on the photo: the monocle lies on its side, framed larger than the default square (1371) so it sits at 0.68, about a buckle's size |

## A new grid or punch

- Draw eight to ten grid lines each way, running past the square.
- The grid is a 1200 px mask, white where the ink is.
- The punch is a 1200 px mask of the sheet, white inside and black outside.
- Cut its edge by hand a little inside the square, so the clear surround is about 3% a side.
- Replacing either changes every logo and icon built afterwards. Rebuild each module's from its `logo-ink.png`.

# Page images

1. Take each screenshot in game. Take the main view with a mouse, the same view on a gamepad, then one per thing the module does.
2. Take them on a release build, with no debug probe or overlay showing: copy one with `scripts/deploy-deck --release` or `bash Libs/JigBoltgripToolkit/tests/deploy.sh mac --release`.
3. Crop each at the screenshot's own size, at least 800 pixels wide, so the module's part shows with what is around it. Never scale an image up, because a page shows a small crop blurred.
4. Cover other players' names in the crops, on frames, nameplates and in chat, with `uv run tools/media/names.py --cover IMAGE...`, then look at each image. It runs on the Mac alone: the Mac's text recognition reads the lines and a local vision model picks the names, so no image leaves the machine. Your own characters stay, listed one a line in `~/.config/jig-boltgrip-toolkit/names.txt` outside every repository. NPC names may stay, and the model covers a few by mistake, which is harmless. `uv run tools/media/cover.py IMAGE X0 Y0 X1 Y1` covers one it missed.
5. Save them in `docs/media/`, numbered by what each shows a player, the main use first (`1-...png`).
6. Build the main image from up to four of them, in that order:

   ```sh
   uv run tools/media/composite.py docs/media/main.png docs/media/1-NAME.png docs/media/4-NAME.png ...
   ```

7. Show `main.png` in the README after the brief description, then every image in a collapsed block.
8. Upload `main.png` and the numbered set to the project page's gallery by hand. The order and the stars are in [rules.md](rules.md), "Project page".
9. Upload an image of 2 MB or more as a lossless WebP copy, because CurseForge refuses it ("upload files smaller than 2 MB"). `composite.py` writes `main.webp` beside `main.png` when that one is too large.

# Translations

Releases ship English. Add a language as a file, written against the game's own translated terms. Ship it once it has been read in game.

## Translation files

- Every string a player reads is a key in the module's `Locales/enUS.lua`, the key being the English text, as `L["Share My Finds"] = true`.
- A language is `Locales/<locale>.lua`, one line per key:

  ```lua
  local addonName = ...
  local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "deDE")
  if not L then return end
  L["Share My Finds"] = "Meine Funde teilen"
  ```

- A key left out shows in English.
- Keep a new file out of the TOC until it has been read in game.
- The kit's own strings are registered as `JigBoltgripToolkit` and translated the same way, in the kit.
- Client languages: deDE, esES, esMX, frFR, itIT, koKR, ptBR, ruRU, zhCN, zhTW.

## Translation rules

1. Translate whole sentences. Never slot a word into another sentence. Word order, case and gender change around the slot.
2. Keep every format argument. Reorder `%s` and `%d` with positions, as `"Aufnahme von %2$s fertig! %1$d Rezept!"`.
3. Use the game's own word for a game term, read by ID, never guessed:

   ```sh
   luajit tools/glossary.lua <build> <locale> <table> <key column> <name column> <key>...
   luajit tools/glossary.lua 1.60.1.71139 deDE SpellName ID Name_lang 7620 3273
   luajit tools/glossary.lua 1.60.1.71139 deDE GlobalStrings BaseTag TagText_lang FRIENDS COMBAT_LABEL
   ```

   - Tables: `GlobalStrings`, `SpellName`, `ItemSparse` (`Display_lang`), `ItemSubClass` (`DisplayName_lang`), `SpellItemEnchantment` (`Name_lang`).
4. Capitalize labels as the game does in that language, not in English Title Case.
5. Keep the voice's beats short and mechanical. Read the game's gnomish devices in that language for the tone (Homing Robot OOX-17/TN's quest text, the Mobile Alert System).
6. Leave working-build lines (logs, development commands) in English.

## Translation checks

`tests/conformance.lua` reads every file in `Locales/`, in the TOC or not. It fails a key the English file lacks and a line that drops or adds a format argument.
