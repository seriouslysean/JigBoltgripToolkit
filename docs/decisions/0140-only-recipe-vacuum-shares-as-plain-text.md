# 0140. Only Recipe Vacuum shares, as plain text, and a group hears each answer once

- Date: 2026-12-21
- Status: accepted, not checked in game
- Scope: kit, Recipe Vacuum, Sparklescope 6000, Buzzbuckle
- Kind: sharing and performance

## Context

Three modules shared through the kit. A find was a table packed with `C_EncodingUtil`, sent as a whisper to each player who asked for it. It took 2,070 lines, AceComm and CallbackHandler, and it sent what no list shows: the class, race and level of the player who found it, the time, the price, the stock and the game build. Buzzbuckle had learned 108 quests' items and nothing it could send, in 199 sessions.

The numbers come from a simulated server that runs the real files, with each prefix held to 10 messages and 1 more a second (PUC Lua 5.1, outside the game). A full list is 1,500 finds.

| Test | Before | Now |
|---|---|---|
| A guild pair, one with a full list | 120 s, 386 messages, 56 KB | 50 s, 109 messages, 14 KB |
| A party of 5 with 500 finds each | 562 s, 2,486 messages, 362 KB | 40 s, 195 messages, 23 KB |
| A guild of 20, all logging in at once | 458 s, 20,028 messages, 2,914 KB | 17 s, 638 messages, 45 KB |
| Saved for one friend's 1,585 finds | 918 KB | 13.5 KB |
| `Share.lua`, compiled | 167 KB | 57 KB |

## Decision

- Only Recipe Vacuum shares. Sparklescope 6000 and Buzzbuckle do not, and load neither `Share.lua` nor its libraries.
- Finds go to the party, the raid, the guild and friends, as the text players read says. A battleground's group is none of these and gets nothing.
- A friend gets where a recipe comes from (trainer, vendor, quest or drop), the place, the faction and the skill it needs. The rest stays in the finder's own save.
- A find is plain text. The module writes, reads and counts it. The kit does everything else.
- An answer goes to the whole group or guild. A new find is sent once, to everyone.
- Finds are numbered by the server's clock.
- Friends' finds are saved as the texts that came, and read again at each login.
- The old format is not read. Its saved finds are dropped once, and the player's own finds stay.
- AceComm and CallbackHandler go. ChatThrottleLib stays.
- Finds are always sent and always taken in, as before (0126), and each module keeps its own connection (0116).

## What it replaces

- 0123: `read` is not told who sent a find, and no report of who found what is kept.
- Group delivery beside whisper, and the comparison of the two in play. There is one way to send.
- 0087: its limits, by the ones in [sharing.md](../sharing.md).
- 0024: a chest is no longer shared.
- The share of zone levels in 0063, which was not built.

## Reasons

- Every message fits the client's 255 bytes, so nothing is split, glued or packed, and one lost message costs one page.
- A message to a group costs the sender the same as a whisper, and serves everyone behind.
- Numbers from the clock go on after a crash without a word to anyone. That took generations, a ledger and two message kinds before.
- One message holds 27 finds as text and held 7 as packed tables. The text is saved as it is.

## Rejected

- Packed tables with shorter names: each message would still be packed and unpacked, and no log or save could be read by eye.
- Reading both formats for a while: every player is a tester, and a full list comes back in about a minute.
- One hello for every find instead of numbers: it cannot tell what is missing.
- Saving a friend's finds by character: it stops one player from speaking in another's name, which needs changed code and has not been seen, and it costs a full list for each character of each friend.

## Known gaps

- [sharing.md](../sharing.md), "Known gaps" and "Not seen in game".

## Versions

- client 1.60.1

## Tests

- `tests/share_spec.lua`, on the simulated server in `tests/shareworld.lua`.

## Reopen if

- A second module has finds that another player lacks and wants.
- A log shows finds that stay short through a session.
