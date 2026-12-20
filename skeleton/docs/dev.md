# Development

## Setup

- Turn on the pre-push hook once per clone with `git config core.hooksPath .githooks`.

## Checks

- `scripts/check` runs the toolkit's shared module check. The pre-push hook and CI run the same.

## Development commands

- `/__COMMAND__ help` lists them.
- `/boltgrip log` shows each addon's run, `log all` shows every addon's lines, and `log clear` empties them. The log is written at `/reload` or logout.

## Release

- Follow "Release" and "Project page" (toolkit `docs/rules.md`).
