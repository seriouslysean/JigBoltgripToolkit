---
name: module-voice
description: The method of writing a module's words - a chat line, voiced or plain, and Jig's story in the README. Start from the agreed behavior or a rough line, then show one checked draft. Use before drafting or changing a line a module says in chat, or its story.
---

# Module voice

Agree what happens before choosing words. Explore the words in drafts, and ship only an approved one.

## Read first

From the toolkit checkout beside the module.

- `docs/rules.md`, "Voice", "Plain text" and "Delivery".
- `docs/lingo.md`, for the game's names and the word bank.

From the module, `Voice.lua` and `docs/voice.md`. From two sibling modules beside it, `Voice.lua`.

## Steps

1. Settle the behavior. Write one plain paragraph.
   - What happened.
   - What the module did about it.
   - What the player can do.
   - How often the line comes, and what turns it off.
   - Ask whether that is the behavior, and stop there.
2. Name the kind of line. It is routine, alert, fault, monitoring or plain notice. Take its form from rules.md.
3. Draft the sentence a person would say. Then put it in the device's terms.
   - Keep the meaning. A reader who skips the flavor still learns what happened.
   - Keep every fact exact.
4. Check the draft before showing it.
   - Put it in the module's `Voice.lua` and `Locales/enUS.lua` on a branch. Run the module's conformance check, `lua Libs/JigBoltgripToolkit/tests/conformance.lua`.
   - Read it against rules.md, "Voice", 1 to 6. The script does not check them all.
5. Show one draft, never a menu, with the plain sentence, the kind of line and two sibling lines beside it.
6. On pushback, say what the draft missed and return to step 1 if the behavior was wrong, else to step 3. Never swap one word and ask again.
7. Record the agreed words exactly, in `Voice.lua`, the locale file and `docs/voice.md`. Run the conformance check again.

## Jig's story

The README's story is Jig talking, and the chat line is his device talking. Keep the two apart.

1. Ask for a rough line before writing, edit it keeping its words, and build only from it and from what the module does.
2. Read every sibling's story, match the gnome rather than the sentences and reuse no opening.
3. Check the draft. These are checks, not an order to write in.
   - It is one small everyday moment, not a tale and not a tour of what the module does.
   - A chore wastes his time, or a friend's.
   - It sounds like Jig talking, quick, matter-of-fact and a little rough, never a caricature or a report of events.
   - He makes do with something at hand, described with a gnomish engineering word or two and then its effect, never a list of how it is built.
   - The device does what the module does.
   - It closes on the smashing that the module really buys. Switch the word sometimes.
   - The sentences are short and plain. Use no colon and no string of "and".
4. Add nothing the rough line did not bring. Give Jig no new belongings or thefts. Use no name from the game. Never say what the device is like.
5. Show one draft beside two siblings, and on pushback rewrite from the rough line. Never swap one word and ask again.

## Report

- For a chat line, the behavior, the words, the kind of line and the check's exit code.
- For a story, the rough line, the draft, and what the draft left out.
