# 0101. A tester build logs only what is listed, and no names

- Date: 2026-11-28
- Status: accepted; to measure in game
- Scope: all modules
- Kind: performance and privacy

## Context

A working build's log is made for the owner's own clients. On the Deck it held 19,672 lines, at the 20,000 cap, with d-pad moves 24% and event counts 15% of its bytes; the save was 3.8 MB and took 100 to 135 ms to load. It also holds character names, other players' names in sharing lines, errors from other addons, and turns on the taint log. A build for friends has to send back finds, drops, boss and sharing results, performance and errors only.

## Decision

- A build is a tester build when its TOC has `X-Toolkit-Build: tester`, stamped on the copy (rules.md, "Tester build").
- It logs an allow list, not a deny list: new lines are left out until a module lists them.
- Names are replaced before a line is written, so none reach the save.
- Amended 2026-11-29: a character's number lives in its own saved table and the account's table holds only a count, so the account's file holds no character ID. The session line carries class, race, level and profession ranks instead.
- Amended 2026-11-29: a tester build has no switch for its log, and every beta and release is a tester build. The module says once that the log is kept and can be sent.

- Amended 2026-11-29: the kit limits a tester build's watch handlers to the events a module lists (`module.testerWatch`), and labels other players under `name` and `target` in every module's lines, not only the share's. Both were Recipe Vacuum's or the share's own code; every module needs them.

- Amended 2026-11-29, replacing "the module says once that the log is kept and can be sent": a module shows no notice of the log. Nothing leaves the disk and the file names nobody, so a notice protects nothing and is one more thing in the player's way. Each module's `docs/using.md` says where the file is and where to send it. Recipe Vacuum's line in its first-choice panel stays, as that panel's own text.

- Amended 2026-11-29: a tester build has none of a module's development commands (entries marked `troubleshooting`); the kit leaves them out when the commands are registered. The values a report needs (Tackletron's key and cast settings, Buffulator's game settings) are a `state` line the kit writes from `module.state` and `module.stateCVars`, in place of a status command a player types and copies from.
- Amended 2026-11-29, replacing "nothing of where the player stands": the place and the position are facts a module takes (`module.testerFacts`), said one way through `lib:Place`. The save already holds each find's map and position, so leaving them out of the log hid nothing, and three modules each wrote the place their own way.
- Amended 2026-12-09 (MINOR 126): a tester build keeps only the share lines the kit lists, in place of every line starting `share `, so a new share line is left out until listed. It keeps the `session` line, each `request` answered, `data sent` only for a send that failed or took more than one message, every failure line and the lines written once a session or on a settings change (sharing.md, "Logging"). `data queued` and the other routine steps are dropped. `probe ignored`, `data ignored`, `request ignored`, `validation ignored` and `row rejected`, which a sender can repeat at will (one a whisper or a row), are counted by reason on the `session` line instead of written. `request` lines stay, one a request, in a beta. Measured on two working-build logs of 2026-12-06 to 2026-12-09, a handheld and a desktop, Recipe Vacuum test build: one sync wrote 2,212 lines in 24 minutes from 3 peers, enough to flush the 4,000-line log: 1,131 `share request` and 1,081 `share data sent`, all 1,081 single-message. Spec: "a tester build keeps requests and failures, drops routine lines and counts ignored messages" (`tests/share_spec.lua`).
- Amended 2026-12-09 (MINOR 126): a tester build holds the latest `zone` line and writes it only just before the module's next line (`core:LogContext`), an `input` line included so the lines stay in time order, stamped with the time it was held. At logout a held zone is dropped before the closing lines (`core:DropContext`, where the timings start and before the share's session line). Every kept line still has its zone before it; a zone change with nothing after it writes nothing. The working build writes every zone line as it comes. No time threshold: one would hide many short runs. Spec: "a tester build writes the latest zone only just before its next kept line" (`tests/loadorder_spec.lua`).
- Amended 2026-12-09 (MINOR 126): a beta and a release are told apart by the TOC's `Version`, both still stamped `tester`. A version holding `alpha` or `beta`, in any case, is a beta and keeps everything above: the rule the release publishes by, as `module-release.yml` runs the BigWigs packager, whose `release.sh` makes a tag holding either word an alpha or beta file. Any other is a release: the kit's own lines only (session, device, character, state, CPU, memory, perf session, input, own errors and blocks, the share's session and failure lines, and `connected`, `chat`, `restrictions` and `prefixes`, which carry why sharing did nothing: `chat_available=false`, `prefix_registered=false`; and `validation` and `validated`, the only lines that say a receiver's cursor went back to 0, and rare: none among the desktop log's 1,131 requests), no timings and no place, plus only what a module lists in `module.releaseKeep` and `module.releaseWatch`, which a beta keeps and runs as well: a release keeps less, never something a beta lacks. Absent, those add nothing, so a release fails toward less and no module has to change. A version in another form reads as a release for the same reason. Specs: "a tester build versioned … keeps a beta's / a release's lines" (`tests/loadorder_spec.lua`); conformance counts `releaseKeep` as kept for the temporary-line check.
- Amended 2026-12-09 (MINOR 126): a saved variable that is not a table is repaired, not left as it is. A fresh table takes its place and keeps the old value under `setAside` (a string, number or boolean; a string up to 65,536 bytes, the kit's `EXPANDED_LIMIT`), then loads as a first run does, so the module works that session and shares. Left as it was, the module ran on an empty copy every session and its share stayed off for good. The player is told once, at that login, through the module's voiced `unreadable` line, else the kit's plain line; the log writes `saved repaired which=<account|character|account,character>`, kept in every build. A newer save beside one that is not a table holds both and touches neither, as a repaired table beside a newer one would pair data of two builds. A newer save alone keeps its rule: untouched, empty copies, share off, told each login, `saved held reason=newer`. No decision owned `LoadSaved` before; this one owns its log lines. Specs: "a saved variable that is … is set aside and started again, told once", "a newer save beside one that is not a table holds both and touches neither" (`tests/loadorder_spec.lua`); "a module running on … save shares only when it can use it" (`tests/share_spec.lua`).
- Amended 2026-12-09 (MINOR 126): a beta and a release write `request ignored`, `validation ignored` and `row rejected` the first time each reason comes in a session, and count the rest on the `session` line. Counted only, a copy taken mid-session or after a crash held nothing of them. The lines are bounded by the reasons the code has, not by the sender. `probe ignored` and `data ignored` stay counted only. Spec: "a beta / a release writes each refusal reason once and counts the rest on the session line" (`tests/share_spec.lua`).
- Amended 2026-12-09 (MINOR 126): a tester build writes a peer's `validation` and `batch rejected reason=unreadable` the first time from each sender in a session and counts the rest on the `session` line (`validation_repeated`, `unreadable_repeated`). A trusted peer on a modified or faulty client can repeat either at will: each answer frees the next validation request, and an unreadable batch leaves the position, so it is asked for again. The senders remembered are the trusted players heard that session, which the guild roster, the friends list and the groups bound. Spec: "a beta / a release writes a peer's first validation and unreadable batch and counts the rest" (`tests/share_spec.lua`).
- Amended 2026-12-09 (MINOR 126): a beta writes `chunks heard` only for the reply to this player's own request, the line read against the sender's `data sent`. Chunks are read while a request is open, so a guild or group sync heard meanwhile wrote one line a batch on every listening beta; those are counted on the `session` line as `split_heard_others`. Spec: "a beta / a working build writes chunks heard only for its own reply and counts the others" (`tests/share_spec.lua`).

## Reasons

- An allow list fails toward less data: a new trace line cannot leak by being forgotten.
- Writing labels, not cleaning names later, keeps the player's and peers' names and character IDs out of the save. Free error text can still hold another player's name, and a module's own data can hold more: each module's docs say what its file holds.
- No switch: nothing leaves the player's disk until they send the file, the file names nobody, and Blizzard's add-on policy has no rule on logging. A log that held names would be off until started.

## Rejected

- Trimming the full log when it is read: the names would already be in the save.

## Tests

- `tests/loadorder_spec.lua`, "a tester build changes no setting, keeps no name, logs only what is listed and runs only listed handlers": it fails when a setting is changed, a name is kept, an unlisted line is written or an unlisted handler is registered.
- In game: save size, load time and login work of a tester build against the working build. Pending.

## Reopen if

- A tester build's log leaves a question unanswered that a listed line would answer.
