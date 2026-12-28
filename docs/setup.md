# Setup

The steps for taking a newer kit, copying test builds and reading what they logged. The rules are in [rules.md](rules.md).

## Newer kit

- Run `tools/sync-modules.sh --no-check` after a kit merge, and let the push run each module's `scripts/check`.
  - It copies the three kit files, the shared `tests/` files, the two deploy scripts and the opening of `AGENTS.md` into each module.
  - It writes the TOC's three `AddonCompartmentFunc` lines, and points the module's workflows at the kit's commit.
  - It stages a new script in git with its execute bit.
  - It skips a module on the one-file kit (`JigBoltgripToolkit-1.0`) and one whose core is newer.
  - It commits nothing.
- Run it with no option on scratch clones before a kit change to a library or shared file merges. It then runs each module's `scripts/check` on the new kit.
- Run `tools/sync-modules.sh --dry-run` to list what differs, with each module's kit `MINOR`, workflow pin and newest released kit.

## Test copies

- Copy a test build with `scripts/deploy-deck` for the Deck or `scripts/deploy-mac` for the Mac. Both run the kit's `tests/deploy.sh`, and `deploy-mac` refuses a link.
- Copy a build to the Deck when asked, with the game running or not. A reload loads it, new Lua files included (Deck, 71619, 2026-12-26), and a new addon's folder needs the game restarted.
- The copy's TOC version becomes `<short>[+]@SS <full hash> <UTC time>`.
  - `+` marks uncommitted work, which the copy keeps as a snapshot commit under `refs/deck/`.
  - With `--release` it is `0.0.0-<short>...` and the TOC's debug block is left out, so the copy logs and looks as a release does. Take page shots on one ([assets.md](assets.md)).
  - With `--beta` it is `0.0.0-beta-<short>...`, the same files with a beta's log. Copy one before a first beta, because no test copy runs what players get.
  - Either one empties the log a working copy of that addon left, so pull the logs first.
- Working builds show one code in the bottom-left corner, `jbg<MINOR>.<four characters>` (`jbg160.1e41`), and releases never show it.
  - Every working log keeps the code beside the builds it stands for, `builds code=jbg160.1e41 list="rv.a81c4ef@08 sc.7bd31fa+@42"`.
  - To name the builds in a screenshot, search the logs for its code.
  - `/boltgrip builds` prints the same list in chat.
- Releases take the tag through `@project-version@`.

Name the test device outside every repository. `tests/deploy.sh` and `tools/deck-pull.sh` read these from the environment, or from the file `JBT_DECK_CONFIG` names (default `~/.config/jig-boltgrip-toolkit/deck.env`).

| Variable | Holds |
|---|---|
| `JBT_DECK_HOST` | The ssh host |
| `JBT_DECK_ADDONS` | The game's `Interface/AddOns` folder |
| `JBT_DECK_SAVED` | The account's `SavedVariables` folder |
| `JBT_DECK_STEAM_SHOTS` | The game's folder under `.local/share/Steam/userdata/<steam id>/760/remote/` |
| `JBT_MAC_ADDONS` | The Mac's `AddOns` folder, by default the Forever client's |

## Smoke test

Run it for each Deck copy before relying on it ([game.md](game.md), "Gamepad UI at a glance").

1. Enable only that module.
2. Open the game menu and AddOns by pad and close them, open and close the bags and open the radial.
3. Reload, run `tools/deck-pull.sh`, then `tools/deck-smoke.sh <Module> <commit>`.
4. Exit 0 passes, 1 is a refusal to fix before anything else and 2 gives no verdict, so run the path again.

Type a module's development commands in chat, which on the Deck is the on-screen keyboard. `/<module> help` lists them.

## Deck logs

- Run `tools/deck-pull.sh` when asked, or once after play on the Deck is over.
  - Each module's line ends with `copy=`, the version of its copy on the Deck. A test copy's commit also gets how far it is `behind` and `ahead` of main as last fetched, when this machine has that commit.
  - It copies every module's saved file and TOC, `taint.log`, the game's `Screenshots` and the Deck's Steam captures in one login.
  - The game may be running. It saves its logs only at logout and reload, so never poll.
  - The Deck keeps a copy of each save until it is pulled, the newest 200 (`tools/deck-keep.sh`), so several reloads between two pulls lose nothing.
- Read `~/.local/share/jig-boltgrip-toolkit/deck/logs/<Module>.log`.
  - Every line carries its date, and lines the game has dropped since stay.
  - A line dated `0000-00-00` came before the first dated line, so its day is not known.
  - A `-- gap` line marks lines the game dropped before they were copied.
- Run `tools/deck-report.sh` for a rundown of a play session. It pulls, then writes what is in no report yet to `reports/<time>.facts.md` in that folder: logins, places, faults, speed, captures and what each addon logged.
  - The `wow-addon-playtest` skill says how to read it and how a rundown looks. Any agent on this machine can use it through a link in its skill folder.
  - `waiting.txt` in that folder names the log lines a check waits for, one a line as `<Module>|^<Lua pattern>|<what it shows when it is right>`, and the report says whether each was seen.
- Keep that folder out of every repository, because it holds character names.

## Mac saves

- Run `tools/deck-keep.sh mac install` once, and again after playing on a new account. The Mac then keeps a copy of every save, in `~/.local/share/jig-boltgrip-toolkit/mac/saves/<account>/<UTC time>.tar.gz`.
- `mac status` says whether the last copy worked and names the newest. `mac remove` stops it and leaves the copies.
- Keep that folder out of every repository too.

## Captures

Screenshots on the Deck are Steam captures (Steam + R1), not the game's binding, so "Capped" means a Steam capture. They land in `game/<app id>/screenshots/` under the pull folder.

- List a test's captures with `tools/captures.sh deck|mac <Module>`, which names each capture since the last mark, the game session it fell in and its full path.
- Open captures only for a reported test, read every one from that test's sessions before answering, then run the `--mark` line the listing ends with.
- Open none taken for another module's test or with no test reported, and run the `--mark` line.
