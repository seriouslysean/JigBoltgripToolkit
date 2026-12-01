# Translations

Releases ship English. Add a language as a file, written against the game's own translated terms; ship it once it has been read in game.

## Translation files

- Every string a player reads is a key in the module's `Locales/enUS.lua`, the key being the English text: `L["Share My Finds"] = true`.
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

1. Translate whole sentences. Never slot a word into another sentence: word order, case and gender change around the slot.
2. Keep every format argument. Reorder `%s` and `%d` with positions: `"Aufnahme von %2$s fertig! %1$d Rezept!"`.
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
