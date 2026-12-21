# 0067. Working-build log lines are logfmt

- Date: 2026-11-27
- Status: accepted, how a line is written and the event counts' timing superseded by 0135
- Scope: all modules
- Kind: working build

## Context

The working-build log is how play becomes data, and both people and tools read it. Its lines had grown into prose: "UNLEARNED profession 171: 38 known recipes marked met at Self Found, 38 new; 15 newly known without a trainer source", sixteen per-row "UI row …" lines per list, and development-tool lines ("LAYOUT not recorded: Open a profession, then run it again.") written on their own.

## Decision

Every log line is logfmt: a short lowercase event name, then `key=value` facts. Keys are lowercase snake_case; a value with a space, a quote or `=` is quoted (`lib.LogValue`); IDs are keys; times are `ms=`/`frames=`. No sentences and no per-row lines: one summary line per build or pass. A development tool logs only when its button is pressed. Rule and examples: `docs/rules.md`, "Working build".

## Amended 2026-11-27: the kit builds the line (MINOR 83)

Modules first hand-formatted their lines (Recipe Vacuum `c2f7863`, Tackletron, Buffulator, Sparklescope). All logs pipe through the kit so there is one standard; a line built in a module breaks DRY and KISS. Now a module passes `lib:Trace(module, "event", "key", value, ...)` and the kit writes the line (`lib.LogLine`); conformance fails any other form. Spec: "the kit writes logfmt lines" (`tests/loadorder_spec.lua`); conformance check "log lines go through the kit's event and pairs".

## Amended 2026-12-09: fewer, shorter kit lines (MINOR 124)

The same facts in fewer bytes, with nothing a module declares. Each one-second flush of event counts is one line, every event and its count by name (`events names=BAG_UPDATE:3,LOOT_READY:1`), in the form of `slow frame`'s `ran=`; the `event name= count=` line is no longer written. A `pad move` keeps `dir` and `to`, and writes `recipe`, `cursor` and `tainted_by` only when set; a missing one means no recipe and a clean cursor. Every working log still gets every move. Measured on two working-build logs of 2026-12-06 to 2026-12-09, a handheld and a desktop, Recipe Vacuum test build: event lines fell from 7,924 to 1,865 and from 9,687 to 1,906, and `pad move` bytes fell 24.5%, with no information lost. Specs: "a flush writes every event's count on one line" and "a pad move writes the cursor's taint only when it is tainted" (`tests/loadorder_spec.lua`).

Amended 2026-12-18 (MINOR 152, `cairn:tppeg`): event counts flush every 10 seconds, and logout writes what is left. The one-second line was 15-62% of every working log. Replayed on nine Deck logs of 2026-12-16 to 2026-12-18, 10-second buckets cut event lines from 28,775 to 7,266 (2.00 to 0.85 MB of text), 21.5% of all entries, with every name and count kept. A ring flushed only around trouble and a noise list were rejected, because either can hide the event that turns out to matter. Specs: "a flush writes every event's count on one line" and "logout writes the event counts still waiting".

## Reasons

- logfmt is the common practice for logs both people and tools read: [Brandur, logfmt](https://brandur.org/logfmt) (Heroku's internal standard, recommended by Splunk), Better Stack's logfmt guide, and Grafana's Loki logging best practices (a readable event plus key-value context).
- `tools/perf-deck` reads keys instead of prose regexes, and still reads the older prose lines kept in saved logs.

## Rejected

- Plain sentences with IDs at the end (the first draft).
- An event name plus a short prose reason.

## Versions

- Kit MINOR 82: the kit's own lines (session, device, zone, events, cvar, pad, blocked, tainted fields, Lua errors, sharing, timings, CPU, memory).
- Recipe Vacuum: every trace line, the per-row lines replaced by one summary line per pass.
- Other modules convert their own lines (2026-11-27).

## Tests

- Kit specs in `tests/loadorder_spec.lua` assert the logfmt forms of tainted fields, timings, blamed addons and event counts.
- `tools/perf-deck` parses both formats (checked on sample lines; the Deck was offline at the time).

## Reopen if

A reader, a person or a tool, cannot find what it needs in a line without the prose.
