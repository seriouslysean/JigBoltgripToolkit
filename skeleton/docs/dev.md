# Development

## Checks

- `scripts/check` runs the toolkit's shared module check. CI runs the same.
- A pre-push hook in the machine's own git config runs it at each push. Run it by hand first where there is none.

## Development commands

- `/__COMMAND__ help` lists them.
- `/boltgrip log` shows each addon's lines this session, `log all` the saved sessions too, and `log clear` empties both but for this session's first line. The log is saved at `/reload` or logout.

## Release

- Follow "Release" and "Project page" (toolkit `docs/rules.md`).
