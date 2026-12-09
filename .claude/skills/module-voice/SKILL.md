---
name: module-voice
description: The method of writing any text a player reads in a toolkit module - a voiced line, a plain notice, a label or tooltip - with the behavior agreed first, the class's rules and the sibling lines read, one checked draft shown, and the owner's words kept. Use before drafting or changing any player-facing words.
---

# Module voice

Write a module's player text the same way every time. A script runs conformance's own text rules on a draft and prints the lines the modules already say; you settle the behavior, classify the line and take its form from the rules. Building is `module-build`; reviewing the batch is `module-review`.

## Read first

From the kit repository (`~/Developer/JigBoltgripToolkit`), the current versions:

- `docs/rules.md`: Part 1; "Writing"; Part 3, "Voice", "Plain text", "Translations", "Delivery"; "Working in a session"; Part 4, "Quiet" and "Voiced lines".
- `docs/options.md`, "Labels", "Headings", "Tooltips", "Notes", for a label, heading, tooltip or note.
- Decisions 0043, 0074, 0084, 0091, 0093, and the module's own voice decisions (for Recipe Vacuum, 0102).
- The module's `Voice.lua`, `docs/voice.md` and `docs/design.md`, "Chat alerts" where it has one.

## Steps

The owner gets two turns, each with one question: first the behavior, then one draft. The draft waits for the yes to the behavior.

1. Settle the behavior before any wording. Write one plain paragraph: what happened, what the module did about it, what the player can do, how often the line is said, and what turns it off. Where step 3's table says "not ruled", state your proposal in the paragraph as a proposal. Ask one question: is this the behavior? Any later change to one of these goes back to this step.

2. Confirm an unclear instruction in one question before building anything on it; never build a guess at a short instruction. This is this skill's own step: the rules do not yet say it.

3. Classify the line and take what the class fixes from the table below. Never fill a "not ruled" cell with a rule of your own: it goes into step 1's paragraph as a proposal.

4. Draft in plain words first: the sentence a person would say. Then put it in the device's register: its noise, game terms first, the device's own terms (rules.md, "Voice", 5 and 8; decision 0084), the word bank for a new monitoring line. Where a device term replaces a plain word, name the swap ("siphoned" for "collected").

5. Check the draft before anyone sees it:

   ```sh
   ~/Developer/JigBoltgripToolkit/tools/voice-check.sh voiced "<noise>" "<report>"
   ~/Developer/JigBoltgripToolkit/tools/voice-check.sh <notice|label|tooltip|note|heading|choice> "<text>"
   ```

   Expected: the line as checked, the rules run, each `FAIL` with its rule, `TEXT PASS` or a count, then the modules read, every voiced line beside the kit by noise and the plain notices. Exit 0 is a pass, 1 a rule failed, 2 a usage error (quote each part). A fail is fixed before the draft is shown. The script checks only what conformance checks; its header lists what is left to you.

6. Show the owner one draft, never a menu of near-identical lines. Beside it:
   - the plain-words sentence, with each swap named;
   - the class, and for an alert or a fault the device's routine noise from the script's output beside the draft's noise;
   - the two or three sibling lines it is modeled on, from the script's output;
   - the rule behind the noise and behind each beat.

   Ask one question.

7. On pushback, re-read the rule the pushback points at, and say in one line what the draft missed; wait for a yes before redrafting (rules.md, "Working in a session"). Never answer by swapping one word and asking again. A correction no rule covers gets its rule proposed to the owner, the first time it costs a round (rules.md, "Writing", 2; "Working in a session").

8. The words are the owner's. Record them verbatim, and write no other player-facing text around them.

9. Then the mechanics the rules already require, each by its rule: the `Voice.lua` entry (rules.md, "Code", "Chat lines"), the locale key ("Translations"), the line's row in the module's `docs/voice.md`, a `SayOnce` key or the Show Chat Alerts gate (the table's Gate column), and a spec only where rules.md, "Tests" calls for one. `scripts/check` exits 0, read by its exit code.

## Classes

Every voiced line also meets rules.md, "Voice", 1 to 5: the noise a short present-tense phrase with no end mark, never repeating the device's name; no "I" and no subject in the report; no doubled words, questions or jokes; exact facts; the device's terms; and the word list (conformance). An item is named by its link.

"Quiet" below is rules.md, Part 4, "Quiet": a line is said only when the module did something the player wants to know, as one line, which can be turned off.

| Class | Noise | Report | Gate | Said |
|---|---|---|---|---|
| Routine | The device's one routine noise ("Voice", 8) | One or more beats, each ending "!" ("Voice", 1); says what is done ("Voice", 8) | Show Chat Alerts, since it repeats (0043) | When the module did something the player wants to know ("Quiet") |
| Alert | Its own noise, not the routine one ("Voice", 8: "clicks rapidly") | Short beats (0093) | Show Chat Alerts if it repeats (0043) | As Routine ("Quiet") |
| Fault | Its own noise ("Voice", 8: "sputters") | Beats ending "!" ("Voice", 1); then the error's exact text on a plain line when there is one ("Delivery") | Show Chat Alerts if it repeats (0043) | As Routine ("Quiet") |
| Monitoring | Not ruled | One fuller diagnostic sentence, two beats at most; an invented reading never carries a number ("Voice", 1 and 3; 0093) | Show Chat Alerts if it repeats (0043) | As Routine ("Quiet") |
| First use | Not ruled | Beats ending "!"; a line that changes a setting ends with its plain effect ("Voice", 3) | Differs, ask the owner: none for a once-ever line (0043), but every line can be turned off ("Quiet") | Once ever, through `lib:SayOnce` (0074; "Quiet") |
| Plain notice | None: `lib:Print`, grey (0091) | Short and dry in the game's words; a Blizzard global string when one says it (0091; "Plain text", 1, 3 and 6) | Not ruled | Not ruled |

- The Show Chat Alerts checkbox: `docs/options.md`, "Order and grouping", 7, which repeats 0043.
- A label, heading, tooltip or note is not in the voice ("Delivery"): it follows `docs/options.md` and "Plain text", in Blizzard's wording.
- Which class a line is, where the rules give no example, is a question for the owner.

## Report

The agreed behavior paragraph; the draft with its class, its sibling lines and its rules; the script's output and exit code; the owner's question. Once the words are agreed: the files changed and `scripts/check`'s exit code.
