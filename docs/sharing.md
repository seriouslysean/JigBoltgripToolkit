# Sharing

A module shares its player's finds with other players of the module, and takes theirs in. The library holds the transport. A module supplies its row shape.

- API: `lib:NewShare` and `lib.wire` on the module's toolkit, the last block of `Work.lua`, since `MINOR` 48.
- Each share has its own frame and AceComm object.
- Scope (`cairn:h1qwg`): party, raid, guild and friends. Public channels are out of scope.
- Finds (found) and what others sent (shared) stay apart.
- Received data is never executed. Every row is validated against game data.

## Sharing sources

- [C_ChatInfo.SendAddonMessage](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage): 255 characters a message, 16 a prefix. A prefix starts with 10 sends and regains 1 a second.
- Forever's API documents, client 1.60.1.71091 (`Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua`, `ChatConstantsDocumentation.lua`): `InChatMessagingLockdown`, `SendAddonMessageResult`, `RegisterAddonMessagePrefixResult`.
- AceComm-3.0 and ChatThrottleLib, embedded in each module's `Libs/`.
- `C_EncodingUtil`: CBOR, deflate, base64, as Blizzard chains them (`Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua:265-283`).
- Not established: how many prefixes a client may register (`MaxPrefixes`), and whether Forever allows `CHANNEL` addon messages. Both wait on public channels.

## Wire and pacing

- One prefix pair per module: `<AddOn><protocol>` and `<AddOn><protocol>D` (`RecipeVacuum2`, `RecipeVacuum2D`).
  - It must fit 16 characters with the `D`, or `NewShare` errors. A longer addon name passes a shorter `spec.prefix`.
- The protocol number is the wire version. Copies with different numbers never hear each other.
  - A new row kind or field needs no bump: an unread kind is skipped and the rest of the batch kept.
- One collection per module, saved as `db.exchange = { id, revision, received }`: `received` is the revision taken so far from each peer.
  - A new entry's revision is the server clock's second (`GetServerTime`), or one past the last when the clock is not past it.
  - A revision is never given twice. A crash before saving, or a save restored from a backup, leaves no peer past the next entry.
  - Revisions leave gaps, which every kit reads. A collection numbered before keeps its numbers; its next entry jumps to the clock.
- Message kinds: `H` (hello), `A` (answer), `O` (offer), `G` (get), `D` (data), each followed by a collection ID and a number.
  - Group delivery adds `W`, `F`, `Q` and `B` ("Group delivery"). Every released kit refuses each on a path it already has.
- Every send is BULK through AceComm. The kit never calls `SendAddonMessage`.
- Nothing is sent during chat lockdown. The share retries when it ends.
- A failed `C_EncodingUtil` step drops the message.
- Size:
  - A reply is one message: AceComm-3.0 sends up to 255 bytes unsplit (`SendCommMessage`). It splits a longer text into chunks of 254 marked only first, next or last, and glues the chunks around a lost one into a shorter message.
  - A reply holds the most rows whose message fits, at most 64, cached per starting revision until a new find.
  - A row too large for one message goes alone, split. The log says so.
  - Hello, answer, offer and request are one message: at most 34 bytes.
  - A reply's header takes up to 46 bytes: an ID of up to 21 characters and two revisions of 10 digits.
- Pacing:
  - one request in flight, a 30 second timeout, two retries;
  - one reply in flight per sender: a request arriving before it has left is dropped;
  - at most 64 replies taken for one request, by every released kit; a peer with more is asked again at its next probe;
  - the sender counts each requester's replies, and whispers an offer after every 64th once it has gone, so a first sync goes on.
  - one answer per channel after 3 seconds of quiet (our choice, not measured with more than one client);
  - no whisper to a name the game said is not playing until that name has been offline.
- Limits before work:
  - an encoded reply over 6000 bytes is not decoded, nor a decompressed one over 65536 bytes read;
  - a header names a collection ID of at most 32 characters and numbers below 2^32, which clock seconds stay below until 2106;
  - a reply never holds more rows than the revisions it covers.
- A player who does not send finds sends no collection ID: each probe carries `0-0` and revision 0.
- Privacy: the ID is saved once per account, so it tells friends, guild and group which characters are one player's. Each sharing module's `docs/using.md` says so.

## What the library does

1. Probes with the collection ID and revision: on joining a guild, group or instance, on reconnecting, when a friend comes online, when a sharing setting changes with receiving on.
2. A peer that is behind whispers a request for everything after its cursor.
3. The owner replies with one batch. The receiver validates, merges, saves its cursor and asks again until the tip.
4. Hears only a friend, guild member or group member. Accepts a reply only from the peer asked, for the range asked.

## Group delivery

A second way to send, beside whisper, to compare the two in play. Three peers each asked 266 times for the same revisions, so the same rows were whispered three times.

- The sender picks the way for its account: `db.exchange.delivery`, `"group"` or absent for whisper.
  - Switch it with `share:SetWay(way)` from the module's debug-only command. No player option.
  - A tagged build always sends by whisper, whatever the save says, and still follows as a receiver.
- Messages, all one message each:
  - `W <id> 1 <way>`: the sender's way, on each group or guild channel. Sent on joining a channel, with each answer to a hello there, after a reconnect, and on every switch, back to whisper included. A switch made in chat lockdown is announced when it lifts.
  - `F <id> 1 <way> <channel>`: a peer's whispered answer, naming the way and version it follows on that channel. A peer follows `group` only at version 1 with receiving on.
  - `Q <id> <after>`: a follower's request for a group send, whispered to the sender. Only a range's first try.
  - `B <id> <after> <through> <rows>`: the reply to `Q` on the channel, the same bytes as `D` after the letter.
- A plain `G` is always answered by whisper: every retry, timeout and unreadable reply asks by `G`.
- The sender answers `Q` on a channel only for a peer that answered `F ... group` there and still shares it. Otherwise it whispers `D`.
  - Party or raid first, then the instance group, then the guild: the smallest audience.
- Requests for the same channel, collection and range made while the send waits in the send queue join it. No time window.
  - One reply in flight per requester, as for whisper. A send frees only the requesters it served, never a newer send's.
  - Each requester's chain offer is whispered once the send has gone.
- A receiver takes `B` only from the player who offered that collection, on a channel it follows that player on, at its own revision for the collection.
  - The first player heard offering a collection ID keeps it for the session, while still a friend, guild or group member. Another player's offer or announce of that ID does not move it. Disconnecting clears it.
  - An empty batch still moves the revision: a reply holds no row for a revision whose entry changed again or was forgotten.
  - At its open request's revision it is the reply to that request, read as `D` is.
  - Otherwise it is passive: the rows merge and the collection's revision moves. A request open with another player stays as it was. A wait for this sender that is now caught up is dropped.
  - At another revision it is logged and left. The receiver's timers ask by `G`, so a lost message sets off no burst of whispers.
  - With no request or wait open to that sender, a timer asks by `G` after 30 seconds. So does an unreadable passive batch.
  - Same checks as `D`: rows against revisions, unreadable replies, lockdown.
- A follower that reaches 64 batches in one request whispers a hello to the sender, which answers with a fresh offer. The sender's chain offer counts requests, which miss batches taken from others' requests.
  - A sender answers no whispered hello within 3 seconds of the last answer, so the follower also asks by `G` after 30 seconds.
- What was agreed on a channel ends when this player leaves it, joins a new group, or stops sharing and receiving. After a reconnect the sender announces again.
- Released kits never announce, so their receivers and senders keep to whisper.

### Comparing the ways in play

- A party of the sender, on a working build switched to group, and receivers on this kit or later, in any build. Each player's log then has these lines.
- Sender: `way answer name=... way=group` per follower. `data queued` and `data sent` per message, with `way`, `channel`, `name` (`-` for a channel), `collection`, `from`, `to`, `bytes`, `chunks`, `all_sent` and `wait_ms`. `group joined` and `group served` with `requesters`.
- Receiver: `way heard ... follows=group`. `asked ... way=group` for a first try. `received` with `way`, `channel` and `passive`. `data ignored way=group reason=...`.
- Loss: a sender's `data sent` against the receivers' `received` for the same `collection` and `from`. `no answer` and a `G` retry after a `Q` are a group send lost.
- Rate: `data sent` lines a second, and `wait_ms`, for each way.
- The `session` line gives `way`, `group_sent`, `group_joined`, `passive_received` and `group_ignored`.

## What a module supplies

```lua
ns.share = toolkit:NewShare(ns.module, {
	protocol = 2,                       -- in both prefixes
	kinds = { trainer = true },         -- row kinds this version reads; every row has a kind in `k`
	wire = function(entry, context) end, -- one found entry as a row of plain numbers, strings and booleans
	validate = function(row) end,       -- true, or false and a reason, for one row of a known kind
	merge = function(rows) end,         -- checked rows into the shared layer; returns whether anything changed
	sending = function() end,           -- the player shares their finds
	receiving = function() end,         -- the player takes others' in
	changed = function() end,           -- optional: after a request's rows were merged, once
})
```

Calls on the share:

- `Load(db, each)`: once saved data is loaded. `each(add)` calls `add(entry, context)` for every found entry.
  - An entry with no revision gets a new one. A counter behind its entries is renumbered under a new collection ID, so peers resync.
  - A row is one revision. Two entries holding one revision, as two saves merged by hand do, are renumbered the same way, once. Every receiver refuses a reply with more rows than revisions, and moves past it.
- `Mark(entry, context)`: a found entry is new or changed. It gets a new revision. Peers are offered it, once per frame.
- `Forget(entry)`: a found entry was removed. No later reply holds it. Peers that took it keep it.
- `Update()`: a sharing setting changed. Connects or disconnects, drops pending requests when receiving stops, offers when sending starts, says hello while receiving is on.
- `Since(after, limit)`: rows after a revision, for an export.
- `Merge(rows)`: the batch checks, then the module's merge. The receive path calls it, and a module's specs can.
- `SelfTest(report, merge, summary)`: see "Working build".
- `SetWay(way)`: `"whisper"` or `"group"`, the way this account sends. See "Group delivery".

Build `validate` from `lib.wire`: `ID`, `Number`, `Coordinate`, `Flag`, `Time` (not ahead of a skewed clock), `Name(value, maxLength)` (no control characters or pipes), `Optional(check, value)`.

Batch rules:

- A batch is a list of tables, at most 64 rows, no gaps. Any other is refused whole, and the cursor moves past it.
- A reply that does not decode is asked for again, as a timed-out one is, and the cursor stays. The log names the step that failed.
- `MINOR` 119 empties every saved cursor once (`exchange.reread`).
- In a good batch an unknown kind is skipped, an invalid row is dropped and counted, and the rest merge. The cursor moves past those too.
- Cursor reset: a build that learns a new kind or shape of row empties `exchange.received` in its own schema step. Rows already held merge to nothing.

## What stays in the module

- The row shape: what `wire` sends and `validate` accepts.
- The two layers: the kit reads and writes neither. `Mark` and `Load` take found entries only. `merge` alone writes the shared layer.
- Never move shared data into found or into the export.
- The settings behind `sending` and `receiving`: separate choices, the connection up while either is on.
- How rows merge. Recipe Vacuum merges per field by the time each was learned, so order never matters.
- AceComm-3.0 and ChatThrottleLib: embed them and list them in the TOC before the kit.

## Logging

Every step goes to the module's log through `lib:Trace`, as events starting `share `, which a tester build keeps. Both directions are logged. Two players' files line up on the responder's `collection` and the revision range. Nothing is built unless the log is on.

- Each message sent, and each not sent with why.
- `send failed`: kind, channel, target, which chunk of how many, one line per chunk not sent.
  - AceComm passes on only ChatThrottleLib's `didSend`, not the client's `SendAddonMessageResult`. ChatThrottleLib retries result 3 itself, so `false` is any other result.
- `heard ... have`: each probe heard, with the cursor held for that peer.
- `request ... collection, to`: each request asked and answered.
- Each refusal with its cause: not trusted, wrong channel, unreadable header, not the reply asked for, receiving off, reply in flight.
- A refused request's causes: `sending_off`, `malformed`, `other_collection`, `nothing_newer`.
- `data queued`: each request and reply as it enters the send queue: kind, way, channel, target, collection, range, bytes.
- `data sent`: each request and reply once its last chunk has gone: the same, then chunks, `all_sent` and `wait_ms`.
  - `all_sent` is the send result the library sees: ChatThrottleLib's `didSend` for each chunk, through AceComm.
- Group delivery's own lines: "Comparing the ways in play".
- `reply split`: a reply of one row too large for one message, with its bytes and chunks.
- While a request is out, the data prefix's chunks are read as they arrive, beside AceComm. A single-chunk message gets no line of its own.
  - `chunks heard`: a split message put together, with `chunks_seen` and `bytes`. Fewer chunks than the sender's `data sent` line is a lost middle chunk.
  - `chunks dropped`: a message AceComm drops. `reason=no_first` is a next or last chunk with no first; `reason=first_again` is a first chunk over an unfinished message.
- Each peer queued or dropped.
- Each batch received, with its collection, size and range, each row rejected with the module's `validate` reason, and the merge result.
- Timeouts, retries, giving up and counter renumbering.
- `connected`: the send and receive switches, again on each settings change.
- `lockdown`: one line with the messages dropped unread when chat lockdown lifts.
- `session`: one line of counts at logout.
- The kit writes the shared frame's events to every sharing module's log.

## Working build

- `share:SelfTest(report, merge, summary)` builds every reply with the real code, checks it against the limits and the header rules, and decodes it.
- It hands the rows to `merge(rows)`: merge into a scratch copy of the module's data and return `changed, skipped`.
- It whispers each reply to the same character over the `<prefix>T` test prefix, to prove it arrives unchanged.
- Not covered, needing two clients: choosing who to share with, and the probe exchange.
- Call it from the module's debug-only command.

## Known gaps

Each gap, who can reach it today, and what would make it worth fixing.

- AceComm buffers a multipart message before the kit checks its sender or size. The 64 KiB expanded limit is checked after decompression.
  - Reach: any player who can send addon messages to a module's prefix. Fix on: a measured memory or frame cost, or a report.
- Rows are limited to what CBOR carries (numbers, strings, booleans, lists, tables).
  - Reach: module authors. Fix on: a module that needs more.
- An ignored-message log line is written for every message that reaches the prefix, trusted or not.
  - Reach: working builds only. Fix on: a log filling with strangers' traffic.
- Any group member is trusted, random dungeon groups included, and no row's source can be checked against game data: a modified client can add made-up sources.
  - One request takes at most 64 replies of 64 rows, and a module caps what one entry keeps. A peer can still fill many entries over many probes.
  - Reach: a group or guild member on a modified client. Never seen. Fix on: a report of invented sources.
- Every client that hears a guild or group probe answers 3 seconds later: one login among N copies makes N answers.
  - Reach: a guild or raid with many copies. Not measured with more than one client. Fix on: a burst seen in a guild-size test.
  - The fix: a random delay, the answer dropped when another at or past our revision arrives first.
- A probe carrying `0-0` with a revision above 0 is queued like any collection, so every client would keep a cursor for it. No copy of the kit sends one.
  - Reach: a friend, guild or group member on a modified client, sending the same rows under their own ID. Never seen.
  - Fix on: a report, or a `0-0` entry in a save's `exchange.received`.
- `db.exchange.received` keeps one number per collection ID heard and is never pruned.
  - Reach: friends, guild and group members, over years or by sending new IDs. Fix on: a save with thousands of IDs. The fix keeps the newest.
- Group delivery is unmeasured on this client. Each is reached by a working build switched to group. Fix on: the comparison's logs.
  - The group and guild channels' message allowance. Retail and Classic document 10 messages and 1 more a second per prefix; Forever states none.
  - Silent loss on a group channel: a send the client reports sent that no member receives. The repair is the receiver's timeout and a `G`.
  - A guild of hundreds: every follower whispers `F` for each `W`, and a request that arrives just after its range's send has gone gets a send of its own.
- Whisper delivery asks any friend, guild or group member who offers a collection ID, so a modified client can offer another player's ID and answer with empty batches. Group delivery takes data only from the first player heard offering it.
  - Reach: a member on a modified client. Never seen. Fix on: a report of rows that stopped arriving from one player.
- Entries marked faster than one a second run the counter ahead of the clock. A save lost after such a burst, and loaded again before the clock passes it, gives those revisions again.
  - Reach: a crash or a restored backup within as many seconds as the burst ran ahead, with a peer that read the burst. Fix on: a report of finds that stopped arriving after a crash.
- Two machines that each hold a copy of one save share one collection ID and give the same revisions to different entries. A peer that read one copy skips the other's entries.
  - Reach: a player who copies the saved variables to a second machine and plays on both. Fix on: a report of finds missing between one player's machines.
- A share's frame and AceComm object belong to the work file that made it: a module on an older work file keeps that file's share code under a newer core.
  - Reach: a module not yet updated. `tests/wire_spec.lua` checks the wire against each released kit.
  - Fix on: a change to a message or header. Raise the protocol number, which is in both prefixes.
