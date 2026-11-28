# 0093. A monitoring line is one fuller diagnostic sentence

- Date: 2026-11-28
- Status: accepted
- Scope: all modules
- Kind: voice
- Amends: 0084

## Context

Every voiced report was a run of short beats. On the Deck, Tackletron's first-use line ("Angling protocol active! Line out! Monitoring bobber for the splash!") read as chopped, where the device is watching something and could report like an instrument.

## Decision

A line where a device watches or measures is a monitoring line:

- It uses one fuller diagnostic sentence, at most two beats in all, each ending in "!".
- It may name an invented reading as flavor ("splash coherence"). An invented reading never carries a number.

Alerts stay short beats. In every line, the game's own terms come first; other on-brand words, invented ones included, may join them. Facts stay exact in every line: counts, names and places are real.

Model: "Angling protocol active! Line extended, sensors monitoring bobber for splash coherence!"

## Reasons

- A watching device reads as working when it names what it watches for; short beats fit an alert.
- An invented reading with a number would look like a fact the player could act on.
- The form is a choice of this toolkit, not a pattern of the game's: the game's robots speak in short beats.

## Rejected

- The fuller sentence for every line: an alert has to be read at a glance.
- Barring invented jargon, as 0084 first did: gnomes invent it, and without it only the plain words that read as chopped are left.

## Tests

- Conformance checks only that a report ends in "!"; review checks the two beats, the fuller sentence and no number on an invented reading.
- Deck: pending.

## Reopen if

- A monitoring line is mistaken for a real measurement.
