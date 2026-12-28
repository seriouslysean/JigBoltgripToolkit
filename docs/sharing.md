# Sharing

A module that shares sends its player's finds to other players of the module, and takes theirs in. `Share.lua` holds the sending, the asking and the saving. The module says how a find is written, read and counted.

- Only Recipe Vacuum shares. Sparklescope 6000 and Buzzbuckle do not: what they learn stays with the player ([decision 0140](decisions/0140-only-recipe-vacuum-shares-as-plain-text.md)).
- Finds go to the party, the raid, the guild, friends, and Battle.net friends on the same realm and faction. Teammates met in a battleground get none, since the text players read names only "your party, your guild and your friends". A party or raid that enters one together goes on sharing. Public channels are out of scope.
- A player's own finds are always sent, and friends' finds always taken in. The level sets only what shows ([decision 0126](decisions/0126-finds-are-always-shared-and-the-level-sets-what-shows.md)).
- Send what the module shows, and nothing about the player who found it.
- Nothing received is ever run as code.

## How finds travel

1. A player who logs in, joins a group or guild, or first sees a friend online says hello with their last number. A friend who comes back says it themselves, and when that comes before the friend list shows them, they are greeted once it does.
2. Whoever hears it answers with theirs. Each of the two now knows whether they are behind.
3. A player who is behind asks, one player at a time, from the number they hold.
4. The answer goes to the whole group or guild, so everyone else who is behind takes the same message. A friend outside both gets a whisper.
5. A new find is sent once, to everyone, 3 seconds after the last one. Whoever missed it sees the gap in the numbers and asks.

## Messages

Every message is one addon message of at most 255 bytes, sent as BULK through ChatThrottleLib under one prefix, `<addon><format>h`. A player's ID is on every one. Numbers are base 36.

| Message | Goes to | Holds |
|---|---|---|
| `H<id> <last> <release>` | channel, friend | Hello: this player's last number, with an answer wanted |
| `A<id> <last> <release>` | whisper, channel | The same, with no answer wanted |
| `G<id> <after>` | whisper | A request for that player's finds after this number |
| `D<id> <after> <reached> <finds>` | channel, friend | The finds numbered after `after`, up to `reached` |

- Finds read `<source>:<find>,<find>;<source>:<find>`. Recipe Vacuum's `v5i3j.13t.26kl.a:5g16,5g14` is a vendor, the map, the spot, the faction and two recipes.
- `<release>` is the version as one number, sent by a tagged build only. It tells a player that a newer release is out.
- The prefix takes 16 characters, so the addon's name and its format take at most 15.
- The module's `format` and the kit's letter are in the prefix, so copies that write differently never hear each other. Raise `format` when the meaning of a text changes. Raise the letter when the messages do.

## Numbers

- Each find gets the number after the last, or the server's time in seconds when that is higher. After a crash the numbers go on from the clock, so a number that was lost is never given again.
- A find that changes gets a new number and is sent again.
- A number is close to the server time its find was made, so whoever hears it can tell about when that player found something.
- A number more than an hour ahead of the clock is refused. Taken, it would hide that player's real finds. A module never marks more than 3,600 finds at once, since their numbers would run past it.
- A burst of finds runs a little ahead of the clock. When a crash takes such numbers back, the player's next hello says so, and the others count from there again.

## Limits

| Limit | Value | Why |
|---|---|---|
| Quiet before a group's or guild's hello, or new finds, go out | 3 s, at most 15 s | A group forms in a burst of events. A friend's hello skips this wait |
| New finds told at once | 4 messages | More are asked for, by those who lack them |
| Wait for an answer | 15 s, 3 tries | A message can be lost |
| Replies before the next player's turn | 16 | A long list holds up nobody |
| Answers to one player's hello | one in 3 s | Nobody can make a client send without end |
| Saved text for one player | 64 KB. All of it is asked for again once a session, then the oldest go | Most of the growth is finds that changed, and a fresh list is short |
| Players saved | 50. The one heard from longest ago goes when a new one's finds arrive, unless that was this session | The save stays small |
| Kept without hearing from a player | 180 days | The same |
| New IDs from one character | 3 a session | One player cannot fill the 50 places |
| Friends' texts read again at login | 20 a frame | No long frame |

- Only a friend, a guild member or a member of the player's own party or raid is heard. A stranger's whisper is refused and logged once.
- Nothing is sent or read in a chat lockdown. A request it cut short is made again when it ends.
  - Its end is a fresh start with the group and the friends heard from.
  - The guild gets an `A`, so whoever is behind asks. A raid of 40 saying hello would draw an answer from every other guild member to each.
- While chat is unavailable, or a newer version's save is held, the share is closed ([decision 0107](decisions/0107-sharing-waits-while-chat-is-unavailable.md)).

## Saved data

`db.exchange` holds `format`, this player's `id` and `last` number, and `players`. Each of `players` holds that player's `last` number, when they were `heard`, the `size`, and their finds as they came.

- The module reads those texts again at each login, the player heard from last at the end. It never saves what it makes of them.
- A text the module refused is saved with the rest and read again at each login.
- An `exchange` of another format is dropped once, with all it held of friends' finds. The player's own finds stay, and get new numbers in their old order.
- The number of an own find is saved on it, as `rev`.
- After joining two saves by hand, delete `exchange`. All finds get new numbers and go out again.
- The ID is one for the account, so it tells friends, guild and group which characters are one player's. Leave IDs out of anything built from saves.

## What a module supplies

```lua
ns.share = toolkit:NewShare(ns.module, {
	format = 3,                                  -- raised when a text changes its meaning
	write = function(entry, context) end,        -- returns the source and the find as texts, or nil for one not shared
	read = function(source, finds, saved) end,   -- returns whether anything changed, how many are new, how many count apart
	changed = function() end,                    -- optional: friends' finds came in
})
```

- Write a source and a find with letters, digits, `.` and `-` only. `toolkit.Base36` and `toolkit.FromBase36` write and read whole numbers up to 2^31 - 1.
- Check every field in `read` before using it. A bad text changes nothing and raises no error.
- `saved` is true for a text from an earlier session. It is no news.
- Keep own finds and friends' finds apart. `read` writes only friends' finds, in a table made new at each login.

| Call | When |
|---|---|
| `share:Load(db, each)` | Once saved data is loaded. `each(add)` calls `add(entry, context)` for every own find, then and whenever someone asks for all of them |
| `share:Mark(entry, context)` | An own find is new, or what `write` makes of it is different now. A mark for anything else sends the same text again, and friends save it again |
| `share:News()` | For chat lines. Returns the finds new since the last call, those counted apart, and once a session whether someone runs a newer release |

List ChatThrottleLib and `Work.lua` before `Share.lua` in the TOC, since it takes both as it loads. A module that does not share lists neither ChatThrottleLib nor `Share.lua`, of which conformance checks only `Share.lua`.

## Log

| Line | Build | Holds |
|---|---|---|
| `share session` | every | At logout: open, players met and saved, and counts of asked, replies, told, finds, refused, gave up, not sent |
| `share send failed` | every | Kind, channel and the client's result |
| `share gave up` | every | Player, ID, reason (`no_answer`, `gone`), the number held and the one wanted |
| `share batch rejected` | beta, working | Player, channel, reason (`stranger`, `unreadable`, `ahead_of_the_clock`, `too_many_ids`) |
| `share synced` | working | Player, ID, replies, finds and seconds |

Each kind of failure is a line the first time in a session. The session line counts them all, in every build.

## Known gaps

- A message the game loses with nothing after it leaves a player short until that player's next find or hello. What a guild member outside the group tells during this player's chat lockdown waits the same way.
  - A lost answer to a hello can cost the whole list for that session. So can one refused because the friend list came back short just then.
  - Reach: anyone. No loss has been seen in game. Fix on: a log where a player's finds stay short through a session.
- A friend outside the guild and the group who answers after three waits of 15 seconds, as from a long loading screen, has been given up on. Their late answer is kept while they are still a friend, and the rest is asked for at their next find or hello.
  - Reach: anyone, rarely. Fix on: `share gave up` in a log beside a friend whose finds stay short.
- An ID is the sender's word, so a friend, guild member or group member can speak in another player's name.
  - One message can hide that player's finds of the next hour from those who hear it. A few hundred can push their finds out of the others' saves. Neither comes back by itself.
  - Such a player can also fill the 50 places over many sessions, and draw pages from another player as fast as the game lets that one send.
  - Reach: a member running changed code. Never seen. Fix on: a report of one player's finds missing, or their ID heard from two characters who are both online.
  - The fix is known: save by character as well as by ID. It costs a full list for each character of each friend, which every honest player would pay.
- A source cannot be checked against the game, so invented finds are taken in.
  - Reach: the same. Fix on: a report of invented sources.
- A player whose game crashes more than twice before any save has a new ID each time, and the fourth is refused until the next login.
  - Reach: anyone, rarely. Fix on: `too_many_ids` in a log nobody caused.
- One save copied to a second machine gives both one ID, and whoever hears the newer find first never asks for the older one.
  - Reach: a player who copies saved data between machines. Fix on: a report of it. Deleting `exchange` on one of them ends it.
- Finds made in a session that crashes are lost. The game saves only at logout and `/reload`.

## Not seen in game

- Two friends outside a guild and a group, by whisper, and the same for Battle.net friends.
- How the game counts a reply to a party or guild against its limit of 10 messages and 1 more a second for a prefix.
- The end of a chat lockdown, and the "no player named" line for an addon whisper.
- Whether the friend list, the group, the guild roster and that line write a character's name as the sender of a message does.
- A party's messages while it is in a battleground.

## Sources

- `Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua`: a chat lockdown hides the text of `CHAT_MSG_SYSTEM`, and nothing of `CHAT_MSG_ADDON`.
- [C_ChatInfo.SendAddonMessage](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage): 255 characters a message, 16 a prefix, 10 messages and 1 more a second.
- `Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua` and `ChatConstantsDocumentation.lua`: `InChatMessagingLockdown`, `SendAddonMessageResult`, `RegisterAddonMessagePrefix`.
- `Blizzard_FriendsFrame/Camelot/FriendsFrame.lua`: which Battle.net friends are on the realm.
