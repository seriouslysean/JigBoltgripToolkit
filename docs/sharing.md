# Sharing

A module shares its player's finds with other players of the module, and takes theirs in. The library holds the transport. A module supplies its row shape.

- API: `lib:NewShare` and `lib.wire` on the module's toolkit, in `Share.lua` since `MINOR` 137, before that in `Work.lua`.
  - List `Libs\JigBoltgripToolkit\Share.lua` in the TOC after `Work.lua`. A module that does not share leaves it out (conformance).
- Each share has its own frame and AceComm object.
- Scope (`cairn:h1qwg`) is party, raid, guild and friends. Public channels are out of scope.
- Finds (found) and what others sent (shared) stay apart.
- Received data is never executed. Every row is validated against game data.

## Sharing sources

- [C_ChatInfo.SendAddonMessage](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage): 255 characters a message, 16 a prefix. A prefix starts with 10 sends and regains 1 a second.
- Forever's API documents, client 1.60.1.71091 (`Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua`, `ChatConstantsDocumentation.lua`): `InChatMessagingLockdown`, `SendAddonMessageResult`, `RegisterAddonMessagePrefixResult`.
- AceComm-3.0 and ChatThrottleLib, embedded in each module's `Libs/`.
- `C_EncodingUtil`: CBOR, deflate, base64, as Blizzard chains them (`Blizzard_CooldownViewer/CooldownViewerSettingsDataStoreSerialization.lua:265-283`).
- Not established, how many prefixes a client may register (`MaxPrefixes`), and whether Forever allows `CHANNEL` addon messages. Both wait on public channels.

## Wire and pacing

- One prefix pair per module: `<AddOn><protocol>g` and `<AddOn><protocol>gD` (`RecipeVacuum2g`, `RecipeVacuum2gD`).
  - It must fit 16 characters with the `D`, or `NewShare` errors. A longer addon name passes a shorter `spec.prefix`.
- The module's protocol number and the kit's transport letter (`g`) are the wire version. Copies with a different number or letter never hear each other.
  - A new row kind or field needs no bump. An unread kind is skipped and the rest of the batch kept.
  - A released kit before transport `g` (`MINOR` 122 and older) has prefixes that end in the protocol's digits. `tests/wire_spec.lua` checks that each takes nothing from the current kit.
  - Released kits from `MINOR` 126 on speak `g` and share with the current one. The same spec holds them to its wire-format source. Change the format only with a new letter.
- One collection per module, saved as `db.exchange`:
  - `id` and `revision`: the collection and its revision counter.
  - `received` and `receivedGeneration`: the revision taken so far from each peer's collection, and the generation it was taken under.
  - `generation`, `exposed` and `ledger`: see "Generations".
- Message kinds, each followed by a collection ID and a generation (`<g>`):
  - `H <id> <g> <tip>` (hello), `A <id> <g> <tip>` (answer) and `O <id> <g> <tip>` (offer): the sender's generation and revision.
  - `G <id> <g> <after>` (get): a request for the rows after a revision, under the generation offered.
  - `D <id> <g> <after> <through> <rows>` (data): the reply.
  - `V <id> <g> <saved> <cursor>` (validate): a receiver's cursor, saved under an earlier generation, for the sender's current one to check.
  - `R <id> <g> <cursor>` (result): the cursor the sender accepts, or 0. `A` is already the answer.
  - Group delivery adds `W`, `F`, `Q` and `B` ("Group delivery").
- Every send is BULK through AceComm. The kit never calls `SendAddonMessage`.
- Nothing is sent during chat lockdown. The share retries when it ends.
  - It greets its channels, the friends who have answered this session and any who came online meanwhile.
  - A probe whispered during the lockdown and dropped unread makes it greet every friend.
  - Known gap: the client may not deliver a message at all in lockdown. A friend whose first hello or answer went that way is not greeted until they come online again or greet the player later. Never seen. Fix on: a friend's finds missing after a lockdown.
- A failed `C_EncodingUtil` step drops the message.
- Size:
  - A reply is one message. AceComm-3.0 sends up to 255 bytes unsplit (`SendCommMessage`). It splits a longer text into chunks of 254 marked only first, next or last, and glues the chunks around a lost one into a shorter message.
  - A reply holds the most rows whose message fits, at most 64, cached per starting revision until a new find.
  - A row too large for one message goes alone, split. The log says so.
  - A reply's header takes at most 63 bytes with a collection ID of 21 characters, the longest the kit makes, so its rows get 192.
  - Hello, answer, offer, request and result are one message, at most 51 bytes with a 21-character ID. A validation request is at most 68.
  - At 32 characters, the longest ID a header may name, a reply's header takes 74 bytes and its rows get 181. The other messages take 62 bytes, and a validation request 79.
- Pacing:
  - One request in flight, a 30 second timeout, two retries.
  - One reply in flight per sender. A request arriving before it has left is dropped.
  - At most 64 replies taken for one request. A peer with more waits its turn again, behind any player already waiting.
    - No probe is needed. A steady group sends none, and a sync once sat idle at the cap until a reload.
  - The sender counts each requester's replies. It whispers an offer after every 64th once it has gone, so a first sync goes on.
  - One answer per channel, 3 seconds after the first hello (chosen, not measured with more than one client). A later hello does not put it off.
  - A hello for a group or guild goes out once its roster has stopped changing for 3 seconds.
    - Joining a channel starts the wait. A roster event restarts it while a hello is due.
    - It never goes more than 15 seconds after the first change.
    - A party forms in a burst of roster events, and a hello sent before the other player is in it reaches no one.
    - Only group and guild events restart it.
    - The channels, the friends and who is trusted are read on the next frame.
    - A friend who comes online is whispered a hello at that read.
    - The 3 seconds is common practice and the 15 a chosen multiple of it, neither measured here.
  - No whisper to a name the game said is not playing. A request to them ends at once, and the next player waiting is asked. They wait, and are asked again at their next whisper or offer.
    - A player heard on a channel whom no whisper reaches raises the game's line once for each offer. Reach: none known. Fix on: repeated `whisper paused` lines for a player still heard.
    - A friend is tried again when the friends list shows them come online.
    - Anyone is tried again once a message from them arrives.
- Limits before work:
  - An encoded reply over 6000 bytes is not decoded, nor a decompressed one over 65536 bytes read.
  - A header names a collection ID of at most 32 characters and numbers below 2^32.
  - A reply never holds more rows than the revisions it covers.
- A player who does not send finds sends no collection ID. Each probe carries `0-0`, the generation `AAAAAAAAAAAAAAAA` and revision 0.
- Privacy.
  - The ID is saved once per account, so it tells friends, guild and group which characters are one player's.
  - A module may save the ID of each player who reported a find (decision 0123). The save then shows what one ID found, where and when. Leave the IDs out of anything built from saves.
  - This doc is where it is disclosed. A module's README does not repeat it.

## What the library does

1. Probes with the collection ID and revision, on joining a guild, group or instance, on reconnecting, when a friend comes online, and when a sharing setting changes with receiving on.
2. A peer that is behind whispers a request for everything after its cursor. A cursor saved under another generation is validated first ("Generations").
3. The player whose rows were asked for replies with one batch. The receiver validates, merges, saves its cursor and asks again until the tip.
4. Hears only a friend, guild member or group member. Accepts a reply only from the peer asked, for the generation and range asked.

## Generations

The game writes saves only at logout or `/reload` ([game.md](game.md), "Saved data"). After a crash a sender's counter rolls back, and its next session gives revisions peers already read to other rows. A generation tells the two sessions apart.

- Each work file makes one generation when it loads, before `PLAYER_LOGIN`.
  - It is three unsigned 32-bit words: `GetServerTime()` and two `math.random(2^31 - 1)` draws. They are packed one by one into 12 bytes and written as 16 characters of unpadded base64url.
  - The time only makes a repeat unlikely. It orders nothing.
- Every message but `W` and `F` carries the sender's generation, and every request the generation it asks of.
- A session flags its generation `exposed` in the save before it queues the first message that carries it. A session that sent none adds nothing.
- `Load` moves a saved generation that was exposed into `ledger`, with the revision it was saved at as its tip.
  - A crashed session saved nothing, so its generation never reaches the ledger.
  - The ledger keeps the newest 4,096 generations, a chosen bound, and drops the oldest first.
- A receiver saves each cursor with its generation, and only once it has read the batch they cover, merged, or refused whole and moved past (see the refused batch under "Known gaps").
- An offer under a generation other than the saved one is validated before any revision is compared.
  - The receiver whispers `V` with its saved generation and cursor.
  - The sender answers `R` with the cursor if that generation is in its ledger and the cursor is at or below its tip, else with 0.
  - The receiver continues from the cursor under the new generation, or starts again from 0. It takes no other number.
  - Revisions up to a ledger tip were saved, and every later session loaded them, so they still name the same rows.
- A cursor saved without a generation counts as 0, so the first sync on this transport pulls everything once.
- Data under a generation other than the one asked of is dropped. A request open under a sender's earlier generation ends when it offers a new one.
- Group delivery binds a collection's offering sender to the generation it offers now.

## Group delivery

A second way to send, beside whisper, to compare the two in play. Three peers each asked 266 times for the same revisions, so the same rows were whispered three times.

- The sender picks the way for its account in `db.exchange.delivery`, `"group"` or absent for whisper.
  - Switch it in a working build with `/<command> shareway group` or `/<command> shareway whisper`. No player option.
  - A tagged build always sends by whisper, whatever the save says, and still follows as a receiver.
- Messages, all one message each:
  - `W <id> 1 <way>`: the sender's way, on each group or guild channel. Sent on joining a channel, with each answer to a hello there, after a reconnect, and on every switch, back to whisper included. A switch made in chat lockdown is announced when it lifts.
  - `F <id> 1 <way> <channel>`: a peer's whispered answer, naming the way and version it follows on that channel. A peer follows `group` only at version 1 with receiving on.
  - `Q <id> <g> <after>`: a follower's request for a group send, whispered to the sender. Only a range's first try.
  - `B <id> <g> <after> <through> <rows>`: the reply to `Q` on the channel, the same bytes as `D` after the letter.
- A plain `G` is always answered by whisper. Every retry, timeout and unreadable reply asks by `G`.
- The sender answers `Q` on a channel only for a peer that answered `F ... group` there and still shares it. Otherwise it whispers `D`.
  - Party or raid first, then the instance group, then the guild. The smallest audience wins.
- Requests for the same channel, collection and range made while the send waits in the send queue join it. No time window.
  - One reply in flight per requester, as for whisper. A send frees only the requesters it served, never a newer send's.
  - Each requester's chain offer is whispered once the send has gone.
- A receiver takes `B` only from the player who offered that collection, under the generation offered, on a channel it follows that player on, at its own revision for the collection.
  - The first player heard offering a collection ID keeps it for the session, while still a friend, guild or group member. Another player's offer or announce of that ID does not move it. Disconnecting clears it.
  - An empty batch still moves the revision. A reply holds no row for a revision whose entry changed again or was forgotten.
  - At its open request's revision it is the reply to that request, read as `D` is.
  - Otherwise it is passive. The rows merge and the collection's revision moves. A request open with another player stays as it was. A wait for this sender that is now caught up is dropped.
  - At another revision it is logged and left. The receiver's timers ask by `G`, so a lost message sets off no burst of whispers.
  - With no request or wait open to that sender, a timer asks by `G` after 30 seconds. So does an unreadable passive batch.
  - Same checks as `D`: rows against revisions, unreadable replies, lockdown.
- A follower that reaches 64 batches in one request whispers a hello to the sender, which answers with a fresh offer. The sender's chain offer counts requests, which miss batches taken from others' requests.
  - A sender answers no whispered hello within 3 seconds of the last answer, so the follower also asks by `G` after 30 seconds.
- What was agreed on a channel ends when this player leaves it, joins a new group, or stops sharing and receiving. After a reconnect the sender announces again.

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
	merge = function(rows, reporter) end, -- checked rows into the shared layer; returns whether anything changed
	sending = function() end,           -- optional: always
	receiving = function() end,         -- optional: always
	changed = function() end,           -- optional: after a request's rows were merged, once
})
```

Calls on the share:

- `Load(db, each)`: once saved data is loaded. `each(add)` calls `add(entry, context)` for every found entry.
  - An entry with no revision gets the next. A counter behind its entries is renumbered under a new collection ID, so peers resync.
  - Moves the saved generation into the ledger if peers heard it, and saves this session's ("Generations").
  - A row is one revision. Two entries holding one revision, as two saves merged by hand do, are renumbered the same way, once. Every receiver refuses a reply with more rows than revisions, and moves past it.
- `Mark(entry, context)`: a found entry is new or changed. It gets the next revision. Peers are offered it, once per frame.
- `Forget(entry)`: a found entry was removed. No later reply holds it. Peers that took it keep it.
- A module running on empty copies of a newer build's save (`LoadSaved`) never connects. `Share:Wanted()` answers false while `module.savedHeld` is set. A save that was not a table is repaired and shares.
- `Update()`: a sharing setting changed. Connects or disconnects, drops pending requests when receiving stops, offers when sending starts, says hello when receiving starts. A call that changes nothing says no hello. The client calls a setting's changed callback on every set, the same value included (`Blizzard_Setting.lua`, `SettingMixin:ApplyValue`).
- `Since(after, limit)`: rows after a revision, for an export.
- `Merge(rows, maxRows, passive, reporter)`: the batch checks, then the module's merge. The receive path calls it, and a module's specs can.
- `SelfTest(report, merge, summary)`: see "Working build".
- `SetWay(way)`: `"whisper"` or `"group"`, the way this account sends. See "Group delivery".

`reporter` says who sent the rows (decision 0123):

- `id`: the collection ID the sender gives, one for each account. Never a name.
- `friend`: whether the character who sent it was on the friends list as the batch arrived. True is reliable. False can be a friend (decision 0123, "Known gaps").
- `at`: the server time the batch arrived.
- It is nil when a module's own spec calls `Merge` without one. `SelfTest` gives its `merge` the rows alone.
- Keep one report for each `id`. A cursor that starts again from 0 brings every row a second time.
- One `id` can come with `friend` true and later false, from a character not on the list. Keep the true.

Build `validate` from `lib.wire`: `ID`, `Number`, `Coordinate`, `Flag`, `Time` (not ahead of a skewed clock), `Name(value, maxLength)` (no control characters or pipes), `Optional(check, value)`.

A `validate` reason:

- Make it a fixed literal in snake_case (`bad_area`). Never build it from the row.
  - A tester build writes the first row of each reason, so row data in it would put a peer's text, a name included, in the player's file.
- The kit writes anything but a string or number as `not_text`.
- The kit cuts a reason to 32 bytes, the longest ID the wire takes. The log does not bound a value.
- The kit writes a control character, `|`, `,` or `:` as `;`.
- The kit counts every reason past 64 an event, the most one batch can give, as `other` with no line in any build, a working build included.
- Enforced by review.

Batch rules:

- A batch is a list of tables, at most 64 rows, no gaps. Any other is refused whole, and the cursor moves past it.
- A reply that does not decode is asked for again, as a timed-out one is, and the cursor stays. The log names the step that failed.
- `MINOR` 119 empties every saved cursor once (`exchange.reread`).
- In a good batch an unknown kind is skipped, an invalid row is dropped and counted, and the rest merge. The cursor moves past those too.
- Cursor reset: a build that learns a new kind or shape of row empties `exchange.received` in its own schema step. Rows already held merge to nothing.

## What stays in the module

- The row shape: what `wire` sends and `validate` accepts.
- The two layers. The kit reads and writes neither. `Mark` and `Load` take found entries only. `merge` alone writes the shared layer.
- Never move shared data into found or into the export.
- What shows of friends' finds. They are taken in at every level (decision 0126). `sending` and `receiving` are given only for a module's own off switch, the connection up while either is on.
- How rows merge. Recipe Vacuum merges per field by the time each was learned, so order never matters.
- AceComm-3.0 and ChatThrottleLib. Embed them and list them in the TOC before the kit.

## Logging

Every step goes to a working build's log through `lib:Trace`, as events starting `share `. Both directions are logged. Two players' files line up on the responder's `collection` and the revision range. Nothing is built unless the log is on.

- A tester build keeps only the share lines the kit lists (`SHARE_RELEASE` and `SHARE_BETA` in `Work.lua`). A share line not listed is left out (decision 0101).
- A release keeps `session`, the failures, `validation`, `validated` and the lines that say why sharing did nothing (`connected`, `chat`, `restrictions`, `prefixes`).
  - `validation` and `validated` are the only lines that say a cursor went back to 0.
- A beta keeps all of these:
  - `session`, the first and last `request` answered of a run, and `data sent` only when `all_sent=false` or `chunks` is over 1.
  - The failures: `request dropped`, `request capped`, `no answer`, `gave up`, `send failed`, `not sent`, `batch rejected`, `rows skipped`, `reply missing`, `wait dropped`, `whisper paused`, `lockdown`, `disconnected`.
  - The lines written once a session or on a settings change: `connected`, `chat`, `restrictions`, `prefixes`, `loaded`, `generation kept`, `counter reset`, `arrival shape`, `own id`, `arrival lookups`.
  - Refusals a sender can repeat at will.
    - `request ignored`, `validation ignored` and `row rejected` are kept the first time each reason comes in a session, so a copy taken mid-session or after a crash holds them.
    - `probe ignored` and `data ignored` are not kept.
    - In every build the `session` line counts each by reason, as `probe_ignored`, `data_ignored`, `request_ignored`, `validation_ignored` and `row_rejected` (`bad_header:2,not_friend_guild_or_group:1`).
    - A reason's own `,` or `:` is written `;`, and a reason that is not a string is written as text.
    - A working build writes each line as well.
  - Lines a trusted peer can bring again at will.
    - `validation` and `validated`. Each answer frees the next validation request, and a peer that changes generation while asked starts a new one.
    - A tester build writes only a reset (the cursor going back, the cause of a re-ask from 0), the first from each sender in a session on each side.
    - It counts confirmations and later resets on the `session` line as `validations_counted` and `validated_counted` (`kept:2,reset:1`). In a working build, which writes each line, both are `-`.
    - The senders it remembers are those that reset, among the trusted players heard that session.
    - `request dropped reason=new_generation` is counted as `request_dropped`, its first written.
    - `batch rejected` for group data no one asked for leaves the position or comes again at will, so it goes through the refusal count (`passive_rejected`), the first of each reason written.
    - Its reasons are `unreadable_<step>`, `more_rows_than_revisions`, `too_many_rows`, `not_a_table` and `gaps`. A batch that decodes is a table, so `not_a_list` comes only from a module calling `Merge`.
    - The reply to this player's own request is written each time, its tries bounding it.

A working build's lines:

- Each message sent, and each not sent with why.
- `send failed`: kind, channel, target, which chunk of how many, one line per chunk not sent.
  - AceComm passes on only ChatThrottleLib's `didSend`, not the client's `SendAddonMessageResult`. ChatThrottleLib retries result 3 itself, so `false` is any other result.
- `heard ... have`: each probe heard, with the cursor held for that peer.
- `request ... collection, to`: each request asked and answered.
- Each refusal with its cause: not trusted, wrong channel, unreadable header, not the reply asked for, receiving off, reply in flight.
- A refused request's causes: `sending_off`, `malformed`, `other_collection`, `other_generation`, `nothing_newer`.
- `validation` and `validation ignored`: each validation request answered, with the cursor and the tip, or refused with its cause. `validated`: the answer a receiver took, and where it goes on from.
- `generation kept`: a saved generation moved into the ledger at load.
- `data queued`: each request and reply as it enters the send queue: kind, way, channel, target, collection, range, bytes.
- `data sent`: each request and reply once its last chunk has gone: the same, then chunks, `all_sent` and `wait_ms`.
  - `all_sent` is the send result the library sees: ChatThrottleLib's `didSend` for each chunk, through AceComm.
- Group delivery's own lines: "Comparing the ways in play".
- `reply split`: a reply of one row too large for one message, with its bytes and chunks.
- While a request is out in a working build, the data prefix's chunks are read as they arrive, beside AceComm. A single-chunk message gets no line of its own. A tester build reads none. Any trusted player's split messages, a guild sync's included, would give a line each.
  - `chunks heard`: a split message put together, with `chunks_seen` and `bytes`. Fewer chunks than the sender's `data sent` line is a lost middle chunk.
  - `chunks dropped`: a message AceComm drops. `reason=no_first` is a next or last chunk with no first. `reason=first_again` is a first chunk over an unfinished message.
- Each peer queued or dropped.
- Each batch received, with its collection, size and range, each row rejected with the module's `validate` reason, and the merge result.
- Timeouts, retries, giving up and counter renumbering.
- `connected`: the send and receive switches, again on each settings change.
- `prefixes`: once a session, whether the client took each prefix (`C_ChatInfo.IsAddonMessagePrefixRegistered`). AceComm drops the result of registering one.
- `restrictions`: once a session, when the share connects, what the client reports that could stop a message.
  - `chat_disabled`, `can_send_chat`, `can_receive_chat`, `muted`, `silenced`, `squelched` (`C_SocialRestrictions`).
  - `lockdown` (`C_ChatInfo.InChatMessagingLockdown`).
  - `trial`, `veteran_trial`, `restricted` (`IsTrialAccount`, `IsVeteranTrialAccount`, `IsRestrictedAccount`) and the character's `level`.
  - `n/a` is a call this client lacks or a secret value.
  - It shows a restriction the client reports. A client may refuse a message without reporting one, so all false proves nothing.
- `arrival shape`: once a session, for the first sender of a message on either prefix, in a working build.
  - Fields: `has_separator`, `head_is_name`, `tail_is_second_part`, `tail_is_realm`, `ambiguate_changed`, `has_space`, `is_unit_name`, `is_unmodified`, `is_first_space_second`, `is_full_name` and `own`, as booleans and no name.
  - The `is_` fields say whether the sender equals each form the client gives of the player's name: `UnitName`, `UnitNameUnmodified`, its two parts joined by a space, and `UnitFullName`.
  - `GetUnitName` is not read. This client's generated documentation does not list it.
  - It shows which form a sender takes in this client, so an own echo counted as another player's can be told from a form the comparison misses.
  - A value the client marks secret reads `n/a`.
  - One test serves every place the share compares a sender with the player (the probe, the way announce, a group send and the arrival counts).
    - The test is Blizzard's `NameUtil.IsPlayerMe` (`Blizzard_FrameXMLUtil/Camelot/NameUtil.lua`), the unmodified name and its second part both equal.
    - The test reads the sender's parts joined by the client's surname separator (a space in this client, measured in game) or split at a hyphen, as a realm is.
    - A sender with no second part is the player's when it equals the player's first part. It carries no second part to compare.
- `own id`: once a session, when a probe carries the player's own collection ID. It gives `own_id=true` and `own_sender`, whether the sender test also took the sender for the player. `own_sender=false` shows a form of sender the test misses.
- `arrival lookups`: once a session for the group channels and once for the guild, for the first sender that is another player.
  - Fields: `channel`, then `party_received`, `party_plain`, `party_head` and `raid_received`, `raid_plain`, `raid_head` (`n/a` outside a raid), or `guild_received`, `guild_plain`, `guild_head`.
  - Each says whether the game's lookup (`UnitInParty`, `UnitInRaid`, the guild member lookup) accepts the sender as received, as `Ambiguate` gives it, or by its first part alone.
  - It measures whether `IsTrusted` can know a peer in this client. No name is logged.
- `realm`: once a session, and once more when a Battle.net friend is first seen online in this game, in a working build.
  - `own_zero` says whether `GetRealmID()` is 0 (`n/a` for a call the client lacks or a secret value).
  - `accounts` counts those friends' characters in this game.
  - `account_zero` counts those whose `realmID` is 0.
  - `account_equal` counts those whose `realmID` equals the player's.
  - `account_same` counts those `C_BattleNet.IsGameAccountOnSameRealm` says are on the player's realm.
  - `same_failed` counts those the call is missing for, errors on, or answers with a secret.
  - The friends test whispers only a character the client says is on the player's realm.
  - No name is logged.
- `lockdown`: one line with the messages dropped unread when chat lockdown lifts.
- `session`: one line of counts at logout. The arrival counts are made while the log is on, as the client delivers each message on one of the share's prefixes, before AceComm, any parse or any trust check. A release does not listen to every addon's messages, so its arrival counts are always 0 and prove nothing.
  - `probe_party`, `probe_raid`, `probe_instance`, `probe_guild`, `probe_whisper`: messages from other players on the probe prefix, by channel. They count hellos, answers, offers and the group kinds alike.
  - `own_party`, `own_raid`, `own_instance`, `own_guild`: the player's own probe messages coming back on a channel.
  - `data_arrived`: messages from other players on the data prefix, a split message counting each chunk.
  - `sends_refused`: chunks the client did not send. AceComm hands on only a boolean (ChatThrottleLib passes the client's `SendAddonMessageResult` as a third argument), so the reason is not counted. Each refused chunk's `send failed` line gives the rest.
  - What they prove.
    - `probe_party=0` with `own_party>0` means the player's party messages come back and no probe-prefix message from another player arrived on the party.
    - `probe_party=0` and `own_party=0` after a send on the party means the player's own message did not come back either.
    - `probe_party>0` means only that some probe-prefix message from another player arrived on the party, of any kind (a hello, an answer, an offer or a group message).
    - What became of it is in `hellos_heard` and `offers_heard`, and in the `heard` and `probe ignored` lines, which name the kind, sender and reason.
    - `probe_party>0` with `hellos_heard=0` is not a refusal. An accepted offer gives exactly that.
  - What they do not prove. A send the client accepted that the other side never received looks the same as the other side's own failure to send, from one side's log. Both players' lines are needed.
- The kit writes the shared frame's events to every sharing module's log.

## What waits, and what is dropped

- At most two messages are with AceComm at once (MINOR 145). The rest wait in the share's own list, since ChatThrottleLib sends whatever it was given.
- As its turn comes a message is dropped if its friend is no longer trusted, its channel is left, sending is off for an offer or rows, or the game is in chat lockdown. Disconnecting drops them all.
- A request's 30 seconds start once it has gone, so a wait behind other messages spends none of its tries.
- A send that raises an error is reported and gives its place back. A disconnect gives every place back.
- The end of a lockdown is heard from `ADDON_RESTRICTION_STATE_CHANGED` for chat alone. The event fires for fights and encounters too.

## Chat unavailable

- While the player's chat is disabled, the account is muted or age verification restricts it, the share does not connect. It sends no hello, offer, request or queued message.
- `work.ChatBlock()` answers why, in Blizzard's words, or nil. `Share:Wanted()` is the one gate ([decision 0107](decisions/0107-sharing-waits-while-chat-is-unavailable.md)).
- The saved settings are not touched. `CHAT_DISABLED_CHANGED` and `CHAT_DISABLED_CHANGE_FAILED` connect or disconnect the share with no reload.
- A trial account, a lapsed one included, counts as unavailable: it cannot send addon messages (https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage, read 2026-12-14). Not seen in game.
- The level row stays changeable, with the reason in red in its tooltip.
- A working build logs `chat chat_available=` on each change and reads `restrictions` again.
- Not seen in game, the row's look, and the connect when chat is turned on.

## Working build

- `share:SelfTest(report, merge, summary)` builds every reply with the real code, checks it against the limits and the header rules, and decodes it.
- It hands the rows to `merge(rows)`. Merge into a scratch copy of the module's data and return `changed, skipped` and, if known, why a row was refused.
- It whispers up to 10 of the replies, spread over the collection, to the same character over the `<prefix>T` test prefix, to prove they arrive unchanged.
  - The whisper goes to the full name, both parts. The game finds nobody by the first part alone (Deck, 2026-12-12).
  - Seen on the Deck (Recipe Vacuum 09a9f1b, 2026-12-12): 10 of 10 replies came back unchanged in 0.8 s.
- Choosing who to share with and the probe exchange are not covered. Each needs two clients.
- `RegisterCommands` gives every module that shares two commands in a working build. Call `NewShare` before it.
  - `sharetest` runs `SelfTest` with the module's `validate` and no merge, and counts the rows that pass against the player's own finds. A failure names the first refused row, its kind and the `validate` reason, `failed_checks` when it gives none, or `unknown_kind`. A later line says how many replies came back through the game. Its lines go to the log as `share self test`.
  - `shareway` shows the way this account sends, and sets it when given one.
  - A command of the same name in the module's own table stays the module's.
  - A tagged build has neither.

## Known gaps

Each gap, who can reach it today, and what would make it worth fixing.

- Two clients in a party of two sent one hello each in the second they joined and heard nothing.
  - The 3 second hold-off, the arrival counts and the `prefixes` line are made to tell a timing cause from a receive-path one. None has been checked in game.
  - A hello at the instant of joining may also be refused by the client (`NotInGroup` is a send result). `sends_refused` shows it.
  - Reach: any two players forming a party. Fix on: the next two-client test's session lines.
- AceComm buffers a multipart message before the kit checks its sender or size. The 64 KiB expanded limit is checked after decompression.
  - Reach: any player who can send addon messages to a module's prefix. Fix on: a measured memory or frame cost, or a report.
- A tester build's "first" (the first of each refusal reason, each sender's first reset) is taken when the line is written, whether or not the line is still in the log later.
  - A log the player clears, or one trimmed at its 4,000 lines, loses it, and the rest of that session only counts.
  - Reach: a tester whose log is cleared or fills in one session. Fix on: a report where the session line counts a cause no line shows.
- Rows are limited to what CBOR carries (numbers, strings, booleans, lists, tables).
  - Reach: module authors. Fix on: a module that needs more.
- A working build writes an ignored-message line for every message that reaches the prefix, trusted or not. A tester build counts them in the `session` line and writes only the first of each reason it keeps.
  - Reach: working builds only. Fix on: a log filling with strangers' traffic.
- Any group member is trusted, random dungeon groups included, and no row's source can be checked against game data. A modified client can add made-up sources.
  - One request takes at most 64 replies of 64 rows, and a module caps what one entry keeps. A peer that keeps answering can still fill many entries.
  - Reach: a group or guild member on a modified client. Never seen. Fix on: a report of invented sources.
- While the client hides who a unit is, `UnitInRaid` can be secret (`UnitDocumentation.lua:1683-1685`) and counts as not in the raid. Such a raid member is trusted only if `UnitInParty`, a friend or the guild says so.
  - Not seen, whether `UnitInParty` is true for another raid subgroup. If not, their messages are refused until the restriction ends.
  - Reach: a raid with a member who is no friend or guild member. Fix on: `not_friend_guild_or_group` for a raid member in a log.
- Every client that hears a guild or group probe answers 3 seconds later. One login among N copies makes N answers.
  - Reach: a guild or raid with many copies. Not measured with more than one client. Fix on: a burst seen in a guild-size test.
  - The fix is a random delay, the answer dropped when another at or past this client's revision arrives first.
- A probe carrying `0-0` with a revision above 0 is queued like any collection, so every client would keep a cursor for it. No copy of the kit sends one.
  - Reach: a friend, guild or group member on a modified client, sending the same rows under their own ID. Never seen.
  - Fix on: a report, or a `0-0` entry in a save's `exchange.received`.
- `db.exchange.received` keeps one number per collection ID heard and is never pruned.
  - Reach: friends, guild and group members, over years or by sending new IDs. Fix on: a save with thousands of IDs. The fix keeps the newest.
- Group delivery is unmeasured on this client. Each is reached by a working build switched to group. Fix on: the comparison's logs.
  - The group and guild channels' message allowance. The wiki gives 10 messages and 1 more a second per prefix, whispers outside instances exempt, and says the server can change it (read 2026-12-14). Not measured here.
  - Silent loss on a group channel: a send the client reports sent that no member receives. The repair is the receiver's timeout and a `G`.
  - A guild of hundreds: every follower whispers `F` for each `W`, and a request that arrives just after its range's send has gone gets a send of its own.
- Whisper delivery asks any friend, guild or group member who offers a collection ID, so a modified client can offer another player's ID and answer with empty batches. Group delivery takes data only from the first player heard offering it.
  - Reach: a member on a modified client. Never seen. Fix on: a report of rows that stopped arriving from one player.
- A share's frame and AceComm object belong to the work file that made it. A module on an older work file keeps that file's share code under a newer core.
  - Reach: a module not yet updated. `tests/wire_spec.lua` checks that a released kit with the current prefixes reads the same wire, and that one with other prefixes takes nothing from it.
  - Fix on: a change to a message or header. Raise the protocol number or the transport letter, which are in both prefixes.
- Rows found in a session that crashes are lost. The session saved nothing, and the next one never sends them.
  - Reach: any player whose game crashes. Fix on: a way to save during a session, which the game does not give.
- Two machines that share a save, and so one collection ID, number rows as one sender. Each session's generation differs, so a receiver validates often and may start again from 0, but the two counters still give one revision to different rows.
  - Reach: a player who copies saved variables between machines. Never seen. Fix on: a report of rows missing between two players' machines.
- Two sessions may draw one generation. Then a crash between them is not seen, and a receiver skips the reused revisions, as before generations (`tests/wire_spec.lua`).
  - The chance is not proven: the width of the seed behind `math.random` on this client is unknown.
  - Reach: any sender, at a rate not measured. Fix on: a seed width measured, or a report of rows missing after a crash.
- A receiver whose saved generation is unknown to the sender, or evicted from its ledger, pulls the whole collection again.
  - Reach: a receiver after its sender crashed, or one that has not synced for 4,096 of the sender's heard sessions. Fix on: a measured cost of such pulls.
- A batch a receiver refuses whole moves its cursor past it, so its rows are never asked for again.
  - Reach: a sender whose replies break the batch rules. Fix on: a report of rows missing behind a refused batch.
