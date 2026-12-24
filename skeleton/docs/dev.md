# Development

## Setup

- Turn on the pre-push hook once per clone with `git config core.hooksPath .githooks`, unless the machine's own pre-push hook already runs `scripts/check`.

## Checks

- `scripts/check` runs the toolkit's shared module check. The pre-push hook and CI run the same.

## Development commands

- `/__COMMAND__ help` lists them.
- `/boltgrip log` shows each addon's lines this session, `log all` the saved sessions too, and `log clear` empties them. The log is saved at `/reload` or logout.

## Release

- Follow "Release" and "Project page" (toolkit `docs/rules.md`).
