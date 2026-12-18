---
name: module-voice
description: The method of writing a chat line in a toolkit module, voiced or plain. Agree the behavior first, then show one checked draft. Use before drafting or changing any line a module says in chat.
---

# Module voice

Agree what happens before choosing words. Explore the words in drafts, and ship only an approved one.

## Read first

From the kit checkout (`~/Developer/JigBoltgripToolkit`).

- `docs/rules.md`, "Voice", "Plain text" and "Delivery".
- `docs/lingo.md`, for the game's names and the word bank.

From the module, `Voice.lua` and `docs/voice.md`. From two sibling modules beside it in `~/Developer`, `Voice.lua`.

## Steps

1. Settle the behavior. Write one plain paragraph.
   - What happened.
   - What the module did about it.
   - What the player can do.
   - How often the line comes, and what turns it off.
   - Ask whether that is the behavior. Stop there.
2. Name the kind of line. It is routine, alert, fault, monitoring or plain notice. Take its form from rules.md.
3. Draft the sentence a person would say. Then put it in the device's terms.
   - Keep the meaning. A reader who skips the flavor still learns what happened.
   - Keep every fact exact.
4. Check the draft before showing it.
   - Put it in the module's `Voice.lua` and `Locales/enUS.lua` on a branch. Run `scripts/check`.
   - Read it against rules.md, "Voice", 1 to 6. The script does not check them all.
5. Show one draft, never a menu. Beside it, put the plain sentence, the kind of line and two sibling lines.
6. On pushback, say what the draft missed. Return to step 1 if the behavior was wrong, else to step 3. Never swap one word and ask again.
7. Record the agreed words exactly, in `Voice.lua`, the locale file and `docs/voice.md`. Run `scripts/check`.

## Report

The behavior, the words, the kind of line, and the check's exit code.
