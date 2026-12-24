- **Diffs are easier to read** in the `agent-sandbox-rebuild` /
  `agent-sandbox-recreate` review and in `sync-harness.sh`: solid green and
  red markers on changed lines, line numbers, dimmed unchanged lines. The
  rebuild review also gets a header per file with `+`/`-` counts, shows
  added files in full instead of only naming them, and shows control
  characters as `?`, so file content cannot hide a change with escape
  sequences. agent-sandbox.zsh 1.8.1: reinstall with
  `scripts/sync-harness.sh --install-shell`.
