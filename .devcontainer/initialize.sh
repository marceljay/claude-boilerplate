#!/bin/sh
# Runs on the HOST before VS Code creates or starts the dev container
# ("initializeCommand" in devcontainer.json; the Dev Containers spec runs it
# on every create and every start). It is the only host-side step of the
# "Reopen in Container" path, and the read-only mounts in devcontainer.json
# depend on it:
#
#   1. Opt-in. Reopen is the less isolated path (host channels, see
#      docs/SECURITY-MODEL.md), so it must be enabled once per host: either
#      AGENT_SANDBOX_ALLOW_VSCODE=1 in the environment VS Code sees, or the marker
#      file ${XDG_CONFIG_HOME:-$HOME/.config}/zsh/agent-sandbox-allow-vscode. Without
#      either the container does not start. The switch lives on the host,
#      never in the repository, so a cloned repo cannot flip it.
#   2. Guards. .git must be a directory holding config and hooks (the mounts
#      need sources); .git/commondir, when present, must hold exactly "."
#      and every .git/worktrees/*/commondir must hold "../..". Anything else
#      redirects git on the host to a config directory the agent controls.
#      An unfinished rebase, am or sequencer run in .git gets a warning (not
#      a refusal): its todo list is writable from inside and may hold `exec`
#      lines that `git rebase --continue` would run on this host.
#   3. Sources. Creates the .git/commondir placeholder (".", no newline) and
#      an empty .vscode/ when missing, so the read-only mounts can bind.
#
# Plain POSIX sh; macOS, Linux and WSL. It never runs git: a planted
# core.fsmonitor or hooksPath is exactly what the guards exist for. The file
# sits in .devcontainer/, read-only inside the container, so the agent cannot
# edit it; review `git diff -- .devcontainer` before a rebuild regardless.
#
# Usage: initialize.sh [project-dir]   (default: current directory)

set -u

dir=${1:-.}
tag="initialize.sh:"
marker="${XDG_CONFIG_HOME:-$HOME/.config}/zsh/agent-sandbox-allow-vscode"

fail() { printf '%s %s\n' "$tag" "$*" >&2; exit 1; }

# 1. Opt-in -------------------------------------------------------------------
if [ "${AGENT_SANDBOX_ALLOW_VSCODE:-}" != 1 ] && [ ! -f "$marker" ]; then
  fail "VS Code \"Reopen in Container\" is not enabled on this host.
  It opens channels from the container back to this machine (SSH agent,
  keychain, editor IPC, \$BROWSER); the recommended way to run the container
  is \`agent-sandbox\` from a host terminal (README, \"Run without VS Code\"). To use
  reopen anyway, once per host:  touch \"$marker\"
  or set AGENT_SANDBOX_ALLOW_VSCODE=1 in the environment VS Code is launched from."
fi

# 2. Guards -------------------------------------------------------------------
[ -d "$dir/.git" ] || fail "$dir/.git is not a directory: open the main worktree, not a linked one (the read-only mounts need .git/config and .git/hooks)"
[ -f "$dir/.git/config" ] && [ -d "$dir/.git/hooks" ] || fail "$dir needs .git/config and .git/hooks for the read-only mounts"

cd_file="$dir/.git/commondir"
if [ -e "$cd_file" ]; then
  # Exactly one byte: `$(cat)` would drop a trailing newline, and ".\n"
  # breaks git on 2.39 instead of being read as ".".
  if [ ! -f "$cd_file" ] || [ "$(wc -c < "$cd_file" | tr -d ' ')" != 1 ] || [ "$(cat "$cd_file")" != "." ]; then
    fail "DANGER: $cd_file exists and does not hold '.'. git on this host would read config and hooks from the directory it names (core.fsmonitor there runs as you). Inspect and remove it before running git in $dir."
  fi
fi
for w in "$dir"/.git/worktrees/*/commondir; do
  [ -e "$w" ] || continue
  [ "$(cat "$w")" = "../.." ] && continue
  fail "DANGER: $w does not hold '../..'. git run inside that worktree on this host would read config and hooks from the directory it names. Inspect and remove it first."
done

# Warn only: the user may have a rebase of their own in progress.
for p in "$dir"/.git/rebase-merge "$dir"/.git/rebase-apply "$dir"/.git/sequencer \
         "$dir"/.git/worktrees/*/rebase-merge "$dir"/.git/worktrees/*/rebase-apply "$dir"/.git/worktrees/*/sequencer; do
  [ -e "$p" ] || continue
  printf '%s WARNING: %s exists: an unfinished rebase, am or cherry-pick/revert sequence. The container can write it, and a rebase todo list can hold exec lines that "git rebase --continue" or "--skip" runs on this host as you. If you did not start it on the host, abort it (git rebase --abort, git am --abort, git cherry-pick --abort); never continue it. Before continuing one of your own, read .git/rebase-merge/git-rebase-todo for exec lines.\n' "$tag" "$p" >&2
done

# 3. Sources ------------------------------------------------------------------
# The firewall's domain allowlist, checked before VS Code builds the image
# with the rule init-firewall.sh applies at container start, so a typo fails
# here in seconds instead of after the whole build. Read only: nothing from
# the project runs. Same pattern as init-firewall.sh and agent-sandbox.zsh
# (_agent_sandbox_check_allowlist); change all three together.
domains="$dir/.devcontainer/allowed-domains.txt"
if [ -f "$domains" ]; then
  bad=$(awk '/^#[ \t\r\v\f]*allow-host-network[ \t\r\v\f]*$/ { next }
    { l = $0; sub(/#.*/, "", l); gsub(/[ \t\r\v\f]/, "", l)
      if (l != "" && l !~ /^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$/)
        printf "  line %d: %s\n", NR, l }' "$domains")
  [ -z "$bad" ] || fail "$domains has lines the firewall rejects at container start
$bad
  Use bare hostnames only (no scheme, path, port or wildcard), then reopen."
fi

if [ ! -e "$cd_file" ]; then
  printf '.' > "$cd_file" || fail "cannot create $cd_file"
  printf '%s created %s placeholder (".") for the read-only mount\n' "$tag" "$cd_file"
fi
[ -d "$dir/.vscode" ] || mkdir -p "$dir/.vscode" || fail "cannot create $dir/.vscode"
exit 0
