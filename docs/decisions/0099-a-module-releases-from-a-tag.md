# 0099. A module releases from a tag

- Date: 2026-11-28
- Status: accepted
- Scope: all modules
- Kind: release

## Context

No module had been released. Recipe Vacuum goes first, as a beta on CurseForge; the others follow once it has worked.

## Decision

- A pushed version tag releases one module, through `.github/workflows/module-release.yml`: the module's checks, then the BigWigs packager at a pinned commit.
- A tag is pushed only after an explicit yes to that version. There is no approval step on GitHub.
- Each module has its own version, `v0.1.0-beta.1` first. "beta" in the tag makes it a beta on GitHub and CurseForge.
- The same zip goes to a GitHub release and to CurseForge. CurseForge needs `X-Curse-Project-ID` in the TOC and the repository secret `CF_API_TOKEN`.
- `CHANGELOG.md` follows Keep a Changelog, in plain words for players. The notes for a version are written and approved before its tag, under a heading with the tag's name, and the release stops when that heading is missing. A change players cannot see adds no line. The packager publishes it (`manual-changelog`), cut down to that version's section and a link to the whole file, because Recipe Vacuum's tenth beta repeated all ten versions.
- Amended 2026-11-29, and replaced by 0135: a release loads no debug block, needs no stamp and logs by its level. It replaced "betas and releases are the same code, with no working log": every beta and release is a tester build (0101), so it keeps its log; the workflow keeps its debug blocks and stamps its TOC. On for simplicity: one build is tested and shipped, and a report comes with its log. Unmeasured: the log's size and login cost on players' clients, to be read from friends' files.
- Problems are reported in the repository's GitHub issues.

## Reasons

- The packager supports Forever and reads the markers and `.pkgmeta` the modules already have (v2.7.0, `release.sh`).
- Run with uploading off, v2.7.0 built a Forever zip of all five modules on 2026-11-28, and every Lua file in them compiled.
- A public beta reaches strangers; the working log holds character names.

## Rejected

- A changelog made from commit messages: they are written for developers.
- One version for the suite: a ready module would wait for the slowest.

## Tests

- The packager's run above. Uploading was untested then.
- The cut-down notes, 2026-12-24: v2.7.0 run on Recipe Vacuum's and Tackletron's last tags with uploading off.

## Reopen if

- A beta needs its players' logs.
