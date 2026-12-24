# Changelog

All notable changes to this boilerplate are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]

## [0.4.0-alpha] - 2026-12-24

Highlights: run Claude Code in a sandboxed container straight from the host
(`agent-sandbox`), a stricter firewall and a documented threat model, fixed
dev-server ports, opt-in vulnerability scanning, and a `sync-harness.sh`
that asks before every change.

**After updating a project:**

- Run `scripts/sync-harness.sh --install-shell` on the host for
  `agent-sandbox.zsh` 1.8.3. The commands are `agent-sandbox …`; the
  earlier `agent …` names are gone.
- Rebuild the container (`agent-sandbox-rebuild`): the Dockerfile and
  firewall changed.
- VS Code's "Reopen in Container" now needs a one-time opt-in per host:
  `touch ~/.config/zsh/agent-sandbox-allow-vscode`.

### Added

- **`agent-sandbox-check [-q] [dir]`: the host-side checks without Docker
  and without attaching.** `agent-sandbox` looks for a `.git/commondir`
  redirect, unlisted nested repositories and an unfinished rebase only
  when it starts; the agent can create the last two afterwards. The new
  command runs the same checks on their own, from any subfolder of the
  project, so they can directly precede git on the host
  (`agent-sandbox-check && git status`). Exit 1 for what `agent-sandbox`
  refuses on, a warning for an unfinished rebase, nothing checked outside
  a project. The README shows an optional zsh function that runs it before
  every `git` typed in that shell; editors and git-aware prompts are not
  covered. The bash shim from `sync-harness.sh --install-shell` gains the
  command.
- **Fixed host ports for `agent-sandbox`.** A `<host>:<container>` line in
  `.devcontainer/agent-sandbox-ports` always publishes on that host port
  (loopback only); a bare port still gets one Docker picks. Before a
  container is created or started, its fixed ports are checked against
  running containers and other programs on the machine; a taken port stops
  the start and names the holder. Fixed pairs reach the container as
  `AGENT_SANDBOX_PORTS`, so `/dev` prints the real URL.
  `agent-sandbox-ports --suggest` reserves a random free block of ten ports
  in 20000-29999 as comments and asks separately, default No, whether to
  publish the first; `sync-harness.sh` asks the same when a project has no
  ports listed or reserved. When the ports file differs from what the
  existing container publishes, `--suggest` and `agent-sandbox` say so and
  offer to recreate it.
- **Host-side `git init` guard.** Sourcing `agent-sandbox.zsh` now asks
  before `git init` runs in a folder that is already a repository: it
  changes nothing useful there but rewrites `.git/config`, which detaches
  an agent-sandbox container's read-only mount until
  `agent-sandbox-recreate`. A fresh `git init`, every other git command and
  non-interactive use pass through; `command git init` bypasses it once,
  `AGENT_SANDBOX_GIT_INIT_GUARD=0` turns it off. `agent-sandbox --version`
  shows the loaded version, flags a stale shell and an inactive guard.
  agent-sandbox.zsh 1.7.1.
  The README's optional per-command check is now
  `AGENT_SANDBOX_GIT_CHECK=1`; an existing `git() { agent-sandbox-check -q
  … }` line placed before the `source` line is taken over automatically.
- **`scripts/agent-sandbox.zsh`: run the dev container from the host without VS
  Code.** `agent-sandbox` builds, creates, starts and attaches (tmux inside) with
  plain Docker: only the project folder, two named volumes and
  `NET_ADMIN`/`NET_RAW` — none of the host channels a VS Code attach opens
  (SSH agent, keychain credential helper, `code` IPC, `$BROWSER`).
  `.devcontainer/`, `.git/hooks/` and `.git/config` are mounted read-only
  (and `.git` itself is a mount point, so it can't be renamed and replaced)
  so an agent can't change what the next rebuild or the host's git runs. The
  firewall is re-applied whenever the OUTPUT policy isn't DROP (checked, not
  assumed); the image is labelled with a hash of `.devcontainer/` and `agent-sandbox`
  warns on drift. `agent-sandbox --setup` creates a one-time container without the
  read-only mounts and with prompts on, for `/init` and the detach script; plain
  `agent-sandbox` refuses to attach to it until `agent-sandbox-rebuild`; `agent-sandbox-rebuild` and
  `agent-sandbox-recreate` list `.devcontainer` changes since the last build and ask
  first, and `agent-sandbox` refuses a same-named container that mounts another
  folder. Also
  `agent-sandbox-rebuild`, `agent-sandbox-recreate`, `agent-sandbox-stop`, `agent-sandbox-ports`,
  `agent-sandbox-shell`; ports come from the per-project
  `.devcontainer/agent-sandbox-ports` (loopback, ephemeral host port).
  `scripts/sync-harness.sh --install-shell` installs it to
  `~/.config/zsh/agent-sandbox.zsh` (plain copy, diff + backup on update, symlinks
  refused, host only) and offers the `~/.zshrc` line; a normal sync offers
  the same at the end. Tested against a stub `docker`
  (`scripts/tests/agent_sandbox_test.zsh`).
- **`cc-update [version]` updates Claude Code inside the container.** Manual
  updates kept breaking: `claude update` and a bare `npm install -g` run from
  `/workspace`, where the repo's `.npmrc` (`ignore-scripts=true`) stops the
  postinstall that links the platform-native binary, leaving "native binary
  not installed". The new shell function (in `claude-harness.zsh`, next to
  `cc`/`ccw`) runs the same hardened install the Dockerfile uses — from
  `$HOME`, with the postinstall explicitly allowed — retries once after
  clearing a half-installed package, and verifies with `claude --version`.
  The Dockerfile now also sets `DISABLE_UPDATES=1`: `DISABLE_AUTOUPDATER`
  only stopped the background check, so a manual `claude update` could still
  brick the install; now it refuses. `CLAUDE_CODE_VERSION` in
  `devcontainer.json` stays `latest` (a per-rebuild snapshot) with a comment
  on when to pin instead. Documented in `.claude/README.md` §7 and `cc-help`.
- **50/72 commit messages are enforced by a hook.** `CLAUDE.md` states the
  rule as hard (title ≤50, blank line, body wrapped at 72) and the new
  `.claude/hooks/commit_msg_check.py` PreToolUse hook rejects a `git commit`
  whose `-m` or heredoc message breaks it. Lines carrying a URL are exempt
  from the 72 limit; editor and on-disk `-F` messages aren't judged.
- **Harness version in the status line.** `sync-harness.sh` and
  `new-project.sh` write the boilerplate's `git describe` output (for
  example `v0.3.0-alpha-95-gab33011`) to the project's
  `.claude/HARNESS_VERSION`, and the status line shows it shortened to
  `harness v0.3.0-alpha+95`. A sync prints the old and the new version.
  A `-dirty` suffix marks a sync from a boilerplate with uncommitted
  changes. The boilerplate's own repo computes the version live.
- **`sync-harness.sh` reports only what changed.** Files and directories
  that already match are counted in one `in sync` line instead of one
  line each, and plain harness files (`.claude/README.md`, `STACKS.md`,
  `init-firewall.sh` and others) are copied only when they differ. Every
  file a sync copies or updates is named on its own line, including
  `.claude/HARNESS_VERSION`, instead of a per-directory count. The rebuild hint appears only when the target's
  `.devcontainer/` changed, and an unchanged harness version prints as
  `(unchanged)`.
- **`lvim` shortcut**: starts Neovim with the file tree open on the left; with file arguments the cursor starts in the first file. Listed in `cc-help`.
- **Neovim in the dev container**: Neovim 0.12.6 (sha256-pinned upstream release, no plugins) and ripgrep are installed, with netrw defaults that make `:Lexplore` a file tree on the left. Gives the `scripts/agent-sandbox.zsh` path an editor without VS Code.
- **`docs/SECURITY-MODEL.md`: the harness threat model.** Fourteen
  scenarios (firewall widening and bypass, `.git/config` and hooks,
  `initializeCommand`, VS Code sockets and `$BROWSER`, copied `.gitconfig`,
  published ports, terminal escape sequences, exfiltration through allowed
  egress, packages, extensions, image inputs, stored credentials, host-side
  harness files), each with vector, gain, current mitigation, residual risk
  and a hand check; a control matrix comparing the `agent-sandbox.zsh` and VS Code
  paths; the post-rebuild verification checklist; and the proposed next
  controls with their trade-offs. README's "Security model" links to it.
- **Opt-in CVE scanning and dependency updates.** `/init` now asks whether
  to add a weekly GitHub Actions workflow that scans the lockfiles and the
  built dev container image with a sha256-pinned Trivy (a fixable
  HIGH/CRITICAL finding fails the run, which emails the owner) and a
  Renovate config (7-day age gate, CVE fixes immediately, annotated
  `*_VERSION` pins). Both ship as templates in `.claude/templates/security/`,
  which `sync-harness.sh` now mirrors; the choice is recorded as
  `Security scanning:` in CUSTOM.md. The boilerplate runs both itself: its
  `renovate.json` also tracks the Dockerfile's sha256-pinned downloads
  (git-delta, Neovim, zsh-in-docker). `new-project.sh` removes the
  boilerplate's copies on detach.
- **`sync-harness.sh` shows what changed since the last sync, and stops
  a downgrade.** Before syncing, it reads the commit recorded in the
  target's `.claude/HARNESS_VERSION` and lists the boilerplate commits
  since then that touched the synced paths, each with its title and
  summary paragraph (newest 25). `--install-shell` does the same for
  `agent-sandbox.zsh`, finding the installed copy's commit by content (or
  by its version line when it was edited). When the boilerplate checkout
  is older than the target's harness or on another branch, it lists the
  commits the sync would remove and asks before going on (default No);
  an installed `agent-sandbox.zsh` newer than the one offered gets a
  DOWNGRADE warning.
- **`tmux` in the image, with a hardened `/etc/tmux.conf`.** `agent-sandbox.zsh`
  attaches to a tmux session so a closed terminal tab doesn't end the Claude
  session. The root-owned config sets `default-shell /bin/zsh`,
  `history-limit 50000`, `mouse on`, and turns off `set-clipboard` (no OSC 52
  writes to the host clipboard) and `allow-passthrough` (no raw escape
  sequences relayed to the host terminal); both are defaults any pane can
  change with `tmux set`, not a boundary.
- **`release` skill: version management.** Until now the only guidance was
  the `log` skill's semver hint. The new skill owns the version: `git fetch
  origin --tags` before any conclusion about what has shipped (a stale local
  ref is how published commits and shipped CHANGELOG sections get rewritten);
  released sections are frozen; the cut is one commit (version file and every
  lockfile copy, `[Unreleased]` → `[x.y.z] - date`, lint + build + suite);
  tags go on the release branch and are verified on the remote; dependency
  upgrades take the version that fixes it, not latest, and all tests passing is
  not evidence that a major upgrade is safe. Stack-agnostic (package.json/Cargo/pyproject/Go
  tags); adapted from a downstream project's skill with its project-specific
  steps removed. `log` now defers to it instead of asking about tagging.
- **`/pr` fallback without `gh`.** When `gh` is missing, unauthenticated, or
  the remote isn't GitHub, `/pr` now writes the description to gitignored
  `.temp/pr-<branch>.md`, pushes the branch, and prints the path plus the
  compare URL — instead of dumping the description into chat or trying to
  install tooling. `.temp/` joins `.gitignore` here and in `/init`'s
  universal base; CLAUDE.md §Git Conventions has the one-line rule.
- **"Needs input" section in STATUS.md, overflow file, and an opt-in review
  page.** Downstream, items waiting on the user's decision kept landing in In
  Progress, where they read as active work. STATUS.md now has a fourth
  section for them (Blockers is external events only); past four items they
  move with full context to `_planning/REVIEW.md` and one pointer line stays.
  `/review` (`.claude/scripts/review_page.py`) renders them as a static
  click-through page — Approve / Needs change / Reject / Skip and notes per
  item, state in localStorage, "Copy decisions" yields a markdown block to
  paste back — opened from the host or served with `--serve`. A new
  `Review page: on | off` baton line (default off; `/init` asks) controls
  whether `update-status` regenerates it after every status edit.
- **Commit message shape is now a hard rule in CLAUDE.md, and session links
  are an `/init` choice.** Seen downstream: titles continued into the body,
  bodies written as if mid-conversation with no scope summary, whimsical
  naming ("front door" for a landing page), and `Claude-Session:` trailers
  appearing in `git log`. CLAUDE.md §Git Conventions now requires a neutral,
  technical title; a body that never continues the title; a body that opens
  with a 1–2 line scope summary readable without the conversation; and no
  session links unless the new `Commit session links:` baton line says `on`.
  `/init` asks (default off) and records the line; `sync-harness.sh` strips
  it on install like the other per-project lines.
- **First in-depth harness audit (2026-09-07), findings applied.** Two
  subagents: a consistency audit (docs vs. wiring vs. behaviour) and a code
  review of every hook and script. What it fixed:
  - `sync-harness.sh` now warns when hook files reached a downstream repo
    but its kept `settings.json` doesn't wire them — before, a hook added
    upstream silently never ran after a refresh.
  - `block_destructive.py` resolves relative `rm` targets against the cwd
    Claude Code reports, not the hook process's; heredoc bodies are stripped
    before parsing, so a script that *contains* `rm -rf /` (or an apostrophe)
    no longer trips it or breaks the quote parser. `bounded_reads.py` shares
    the stripper, treats `> file` as bounded output, and survives a typo in
    its env overrides.
  - `init-firewall.sh` skips GitHub's IPv6 ranges instead of aborting
    container provisioning on them.
  - `new-project.sh` escapes the folder name before the `sed` that renames
    the container; the status line prints `ctx ?` instead of going blank
    without `jq`; `log_subagent.py` skips a malformed transcript line instead
    of discarding the run.
  - Docs: root README's file inventory listed four of eight hooks and no
    SessionStart event; the status line was undocumented (now in
    `.claude/README.md` §2 with the `TZ` note); "removes the README" was
    "renames it to BOILERPLATE.md" in four places; the deny-list example
    cited spellings the deny list now has; a dangling STACKS.md section
    reference; three slightly different STATUS.md templates unified; all
    SessionStart/PreCompact hooks now `cd "$CLAUDE_PROJECT_DIR"` first.
  - `memory-backup/` is documented as deliberately committed (so: no
    secrets); the TS/vitest example files in `systematic-debugging` are
    noted in ATTRIBUTION as upstream examples, not a stack assumption.
- Supply-chain hardening (2026-07-15). Root `.npmrc` with
  `ignore-scripts=true` (no install-time code execution — the main npm
  attack vector; caveat comments cover native-build packages and own
  pre/post hooks) and `save-exact=true`. New **Supply-chain hardening**
  section in `.devcontainer/STACKS.md`: the never-install-day-zero
  principle (~7-day minimum release age), lockfile + frozen-CI baseline,
  per-ecosystem guidance (pnpm `minimumReleaseAge` as the strongest native
  option, yarn `enableScripts: false`, Go's structural safety, cargo
  `--locked`/`cargo-deny`/`cargo-vet`, uv `exclude-newer`), and
  Renovate/Dependabot cooldown as the universal age gate. `sync-harness.sh`
  now carries `.npmrc` in its ask-first group.

### Changed

- **The `agent` command family is renamed `agent-sandbox`.** Host-side
  commands are `agent-sandbox`, `agent-sandbox-setup`, `agent-sandbox-shell`,
  `agent-sandbox-rebuild`, `agent-sandbox-recreate`, `agent-sandbox-stop`,
  `agent-sandbox-ports`; the file is `scripts/agent-sandbox.zsh`, installed to
  `~/.config/zsh/agent-sandbox.zsh`; the per-project lists are
  `.devcontainer/agent-sandbox-ports` and `.devcontainer/agent-sandbox-nested-repos`;
  the environment variables are `AGENT_SANDBOX_CONTAINER_NAME`,
  `AGENT_SANDBOX_TZ` and `AGENT_SANDBOX_ALLOW_VSCODE`, the reopen marker file
  `~/.config/zsh/agent-sandbox-allow-vscode`, the image labels
  `agent-sandbox.*`, the host state directory `~/.cache/agent-sandbox/`.
  `agent` alone was too generic next to the AI agent the docs talk about.
  Migration: `sync-harness.sh --install-shell` offers to remove the old
  `agent.zsh` and rewrite the `.zshrc` line; a sync renames a target's
  `agent-ports` and `agent-nested-repos`. Container and volume names
  (`claude-<folder>`) do not change, so existing containers are picked up.
- **Changelog entries are per-change fragments, not edits to `CHANGELOG.md`.**
  Several agents on separate branches or worktrees all inserted at the top
  of `[Unreleased]` and conflicted at the same spot on every merge. Now the
  `log` skill writes `changelog.d/<slug>.<type>.md` on the branch;
  `.claude/scripts/changelog_fold.py` folds fragments into `[Unreleased]`
  (or into the new version section at a `release` cut) on the release
  branch only; `/pr` checks the branch carries its fragment; `/status`
  counts pending fragments as recently completed. `Changelog: fragments |
  inline` in CUSTOM.md records the choice (`/init` asks; fragments is the
  default). This entry is the first fragment.
- **Clipboard threat model**: `docs/SECURITY-MODEL.md` §4.8 now lists the clipboard exploit paths and the safe ways to copy and paste. It corrects the earlier claim that `set-clipboard off` stops the container from writing the host clipboard: `tmux set-buffer -w` and `tmux refresh-client -l` bypass it, so the host terminal's clipboard permission is the real control. README tells iTerm2 users to keep that permission off and to copy with Option-drag.
- **Dependency updates:** git-delta 0.18.2 → 0.24.0, Neovim 0.12.6 →
  0.13.0 and zsh-in-docker 1.2.0 → 1.2.1 in the dev container image (the
  shell no longer overwrites an existing `TERM` with `xterm`); Trivy 0.76.2
  → 0.77.0 and the Ubuntu 26.04 runner in the security scan workflow and
  its project template. Rebuild the container to get the image updates.
- **Diffs are easier to read** in the `agent-sandbox-rebuild` /
  `agent-sandbox-recreate` review and in `sync-harness.sh`: solid green and
  red markers on changed lines, line numbers, dimmed unchanged lines. The
  rebuild review also gets a header per file with `+`/`-` counts, shows
  added files in full instead of only naming them, and shows control
  characters as `?`, so file content cannot hide a change with escape
  sequences. agent-sandbox.zsh 1.8.3: reinstall with
  `scripts/sync-harness.sh --install-shell`.
- **Firewall: no blanket SSH or DNS, IPv6 blocked, re-runnable on a live
  container.** `init-firewall.sh` no longer opens TCP 22 to the world
  (GitHub SSH is covered by GitHub's IP ranges) or UDP 53 to any resolver
  (DNS tunnelling); DNS is allowed only to the nameservers in
  `/etc/resolv.conf` plus loopback. `ip6tables` drops all IPv6 egress.
  Outbound to the Docker gateway's /24 is off unless `allowed-domains.txt`
  carries the `# allow-host-network` directive (inbound from it stays open
  for published ports). The script now fetches GitHub meta and resolves all
  domains *before* touching rules, builds the ipset beside the old one and
  `ipset swap`s it, and replaces the filter table in one `iptables-restore`
  — so `sudo /usr/local/bin/init-firewall.sh` on a running container works
  and stays fail-closed, and the nat/mangle tables (Docker's DNS redirect)
  are never flushed. New self-tests: DNS still resolves, TCP 22 to a
  non-GitHub address blocked, DNS to a foreign resolver blocked, IPv6
  egress blocked where IPv6 exists.
- **Linux hosts are first-class for `agent-sandbox.zsh`.** The image takes
  `USER_UID`/`USER_GID` build args and renumbers the `node` user, and
  `agent-sandbox` passes the host's ids on Linux (native Docker Engine keeps host
  ownership on bind mounts, so a uid-1000 container could not write a repo
  owned by uid 1001); the image is labelled with the uid it was built for
  and `agent-sandbox` warns on mismatch. `sync-harness.sh --install-shell` detects a
  bash login shell and offers a `~/.bashrc` block that runs the functions
  through `zsh -c`. README and `docs/SECURITY-MODEL.md` are host-neutral,
  with Linux notes: shared kernel (no VM), the gateway being the host,
  Docker-group hygiene, terminal and credential-helper equivalents.
- **README restructured.** Numbered sections and subsections (1 to 5, with
  3.1 to 3.10 under the dev container), a table of contents to match, long
  paragraphs split by topic, and the sandbox-versus-reopen comparison
  rewritten as a list. Six Mermaid diagrams render on GitHub: the two
  getting-started paths, the host/container/firewall arrangement, the
  `agent-sandbox` start sequence, the read-only mounts inside
  `/workspace`, the firewall's decision order, and the STATUS.md to
  CHANGELOG.md item flow. The security model's ASCII attack-surface map is
  now a Mermaid diagram too. Section links from other documents point at the
  new anchors.
- **README documents the security model honestly.** New "Run without VS
  Code (recommended)" section (install, commands, setup mode, ports, drift
  warnings, what you give up) and a "Security model" section listing the VS
  Code host channels, the bind-mount risks (`.devcontainer`, `.git/hooks`,
  `.git/config` are executed by the host), and the firewall's known limits
  (GitHub-wide egress, DNS tunnelling until a filtering resolver exists);
  the firewall section no longer lists SSH, telemetry hosts or "the host
  LAN" as allowed. macOS notes: iTerm2 3.6.10+, no `tmux -CC` for agent
  sessions, window-title reporting off, what Docker Desktop's first-run
  prompt grants. `.claude/README.md` §7, `CLAUDE.md`'s runtime bullet and
  STACKS.md cover both container paths.
- **Security model restructured.** `docs/SECURITY-MODEL.md` gains a table
  of contents and numbered sections: 1 scope (trusted and not trusted, the
  two start paths, Linux hosts), 2 assets, 3 attack surface map (now a
  Mermaid diagram), 4 threat scenarios as 4.1 to 4.14 (scenario n is
  section 4.n, so existing "scenario 3" references still hold), 5 control
  matrix, 6 verification checklist grouped into firewall, read-only mounts and
  git, VS Code reopen path, sandbox lifecycle, host and terminal, and 7
  open items with the accepted residuals as their own subsection.
  Each scenario's vector, gain, mitigation, residual and verify fields are
  bullets, and the attack surface diagram is a compact top-down layout
  with numbered channels explained in a table below it.
- **Status line shows git position and dev-server state next to `ctx`.**
  `usage-statusline.sh` now appends `branch@sha` of the checked-out commit
  (plus `↑n ↓m` ahead/behind the upstream when non-zero, `wt:<name>` inside
  a linked worktree, `@sha` alone on a detached HEAD) and, only for projects that have a dev server (recorded `Dev port:`,
  package.json dev/start/serve script, Django, Makefile target, or a
  Vite/Next/Astro/Nuxt/SvelteKit config), `dev server up :<port>` /
  `dev server down`, probing the recorded port first, then the common dev
  ports. Segments degrade
  to being omitted when git, `jq`, or `ss` are unavailable. `/dev` now names
  `CUSTOM.md` as where `Dev port:` lives, matching the other per-project lines.
- **`sync-harness.sh` no longer overwrites local edits in the mirrored
  `.claude/` directories, and no longer asks about a project's own
  files.** Each file in `commands/`, `skills/`, `agents/`, `hooks/` and
  `scripts/` is checked against the boilerplate's git history. A copy
  that matches a past boilerplate version is updated without a prompt; a
  copy that matches none was edited in the project, so the script shows
  the diff and offers overwrite, keep, or keep plus a `.upstream` copy.
  A file only the target has is listed for deletion only when the
  boilerplate once shipped that path, together with the commit that
  removed it; any other target-only file is the project's own and is
  kept. Emptied folders are removed along with retired files. Each
  directory reports `in sync` or a count of new, updated and kept files
  instead of the old `mirrored` line. Without git history (no `.git`, or
  a shallow clone) it falls back to asking about every target-only file.
- **Claude Code telemetry and error reporting are switched off; `sentry.io`
  and `statsig.com` leave the firewall allowlist.** Both hosts accept posts
  from anyone with their own project key, so an open path to them was an
  exfiltration channel. `DISABLE_ERROR_REPORTING=1` and `DISABLE_TELEMETRY=1`
  are set in `devcontainer.json`'s `containerEnv` and by `agent-sandbox.zsh`
  (names verified against the Claude Code docs; the umbrella
  `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` was not used because it also
  disables `/feedback` and update checks). Side effect: `DISABLE_TELEMETRY`
  stops feature-flag evaluation, so Remote Control is unavailable in the
  container. `api.x.ai` moved to a commented optional entry; the VS Code
  marketplace hosts stay, marked as needed only for the VS Code attach path.
  `devcontainer.json` also gains a commented-out hardened `remoteEnv` block
  (blank `BROWSER`, `SSH_AUTH_SOCK`, `VSCODE_IPC_HOOK_CLI`,
  `REMOTE_CONTAINERS_IPC`, `GIT_ASKPASS`) with a note that it only hides the
  channels and breaks `/dev`'s browser opening — off by default.
- **VS Code "Reopen in Container" now needs a per-host opt-in and carries
  the same read-only mounts as `agent-sandbox`.** `devcontainer.json` gains an
  `initializeCommand` that runs the new `.devcontainer/initialize.sh` on
  the host before every create and start: it refuses unless
  `AGENT_SANDBOX_ALLOW_VSCODE=1` is set or `~/.config/zsh/agent-sandbox-allow-vscode`
  exists (both outside the repository, so a cloned repo cannot flip it),
  refuses a `.git/commondir` or `.git/worktrees/*/commondir` that
  redirects git, creates the `.git/commondir` placeholder and `.vscode/`
  when missing, and never runs git. The `mounts` list binds `.git` as its
  own mount point and `.devcontainer`, `.vscode`, `.git/config`,
  `.git/hooks` and `.git/commondir` read-only, so what the host executes
  cannot be changed from inside on either path. `/init` therefore hands
  `.devcontainer` edits to the host on the reopen path too; `agent-sandbox --setup`
  stays the writable container. `sync-harness.sh` mirrors `initialize.sh`
  and warns when a kept `devcontainer.json` lacks the wiring.
  Tests: `scripts/tests/initialize_sh_test.sh`. Still missing on the
  reopen path: the nested-repository check, `.git/modules/**/config`
  mounts and the drift gate.
- **PR descriptions list the branch's commits.** The `/pr` template has a
  mandatory Commits section: one line per commit, oldest first, short sha
  and the commit title verbatim from `git log`. Applies to both the `gh`
  path and the `.temp/` file fallback; CLAUDE.md carries the one-line rule
  so it holds when a PR is asked for in prose.
- **`sync-harness.sh` output is readable at a glance.** Prompts were a bare
  `path: [y/N]` line right under a unified diff and got lost in it. Every
  question now sits after a blank line and a dim ruler, as a bold `?`
  question with the choices dimmed beside it; diffs colour `+`/`-`/`@@`;
  status words are weighted (`WARNING` red, `overwrote`/`moved`/`created`
  yellow, `in sync`/`kept` dim). All of it degrades to plain text when
  piped, under `NO_COLOR`, or with `TERM=dumb`.
- **Per-project choices move out of the synced `.claude/CLAUDE.md` into
  `.claude/CUSTOM.md`, which wins on conflict.** Two downstream repos deviate
  from the defaults — `.claude/` gitignored as personal tooling, STATUS.md
  tracked at the root for contributors — and Claude reported the deviation
  as a contradiction, because the recorded lines lived inside the very file
  `sync-harness.sh` overwrites and that file described the defaults as
  rules. Now `.claude/CLAUDE.md` is pure harness, opens with "CUSTOM.md
  wins", and imports it with `@CUSTOM.md`; CUSTOM.md has `## Harness
  settings` (the six recorded lines; `STATUS.md:` may carry a path) and
  `## Deviations`. `/init` fills it, `/remember` routes behavioural
  preferences there, a sync creates the stub when missing and moves any
  lines older copies still had in `.claude/CLAUDE.md` before offering to
  overwrite it, and `new-project.sh` resets it on detach.
- **CLAUDE.md trimmed by a third (10.4 KB → 6.9 KB, 185 → 135 lines) with
  no rule removed.** It is loaded on every message, and the 2026-09-07
  audit found the same rationale stated up to five times across CLAUDE.md,
  README §6, skills, and hook docstrings. Every imperative stays; the
  anecdotes ("28 open boxes"), the three-option policy menus (now one line
  each: "if no line is recorded, ask and record"), and the Preference
  Persistence routing prose (now a pointer to `/remember`) moved out or
  collapsed. All six per-project baton lines and every section name that
  `/init`, `/remember`, and `sync-harness.sh` grep for are unchanged.
- **`backlog` skill folded into `update-status`.** Its trigger phrases moved
  into update-status's description and its steps into a "Backlog mode"
  section; the @ds1 credit moved to ATTRIBUTION.md. Three project-state
  skills instead of four: one less competing auto-fire trigger and ~250
  chars less loaded on every message. The audit's body-overlap check showed
  the reconcile rule stated three times across the four skills.
- **Status line shows context-window fill next to the rate limits**
  (`… │ ctx 37%`). It was only shown as the fallback before rate-limit data
  arrived; it is the number that says when to `/clear` or `/compact`, and the
  5h/7d limits say nothing about it.
- **Bash hooks are silent on empty stdin.** Running `block_destructive.py`
  or `bounded_reads.py` by hand with no input logged a JSON traceback to
  `hook_errors.log` (the one stale entry there dated from 2026-07-04); now
  they just exit 0.
- **STATUS.md never holds finished work — enforced.** The backlog had grown
  parentheticals like "(b) done 2026-07-06" and "option A shipped
  2026-07-07" on partially-done items: the past leaking into the queue, which
  is exactly what the one-home-per-item rule forbids. CLAUDE.md §Project
  State and the `update-status` skill now say to split such items (shipped
  part → CHANGELOG, remainder stays clean), and the SessionStart staleness
  hook has a third check, `STATUS_DONE_ITEMS`, that greps for
  done-annotations and prints the offending lines.
- **`bounded_reads.py` PreToolUse hook + sharper "read bounded" wording.** A
  downstream project measured Bash output at 16% of the context window, half
  of it avoidable: `cat STATUS.md` (65 KB) in one shot, whole component files
  for 20 needed lines, full `npm audit`/`npm outdated` tables for four
  fields. Root cause: auto mode says "read with `cat`/`sed -n` rather than
  `Read`", CLAUDE.md said "use `offset`/`limit`" — the two pulled apart and
  the unbounded one won. The hook blocks a bare `cat` past ~250 lines /
  20 KB (piped output is exempt) and replies with the size and the bounded
  forms; CLAUDE.md §Token Optimization now names the Bash forms explicitly
  and says to project structured output through `--json | jq`.
- **`platform.claude.com` in the default firewall allowlist.** It is the
  OAuth token-exchange host behind `claude` sign-in and `/login`. It shares
  an IP with `api.anthropic.com` today, which is the only reason first-run
  sign-in inside the container ever worked; listed explicitly so a CDN change
  can't silently break it.
- **README "Signing in" section.** The getting-started path never said how
  to authenticate: first-run sign-in without a browser (URL on the host,
  paste the code back), where credentials persist (the `~/.claude` volume)
  and what wipes them, `claude auth status`/`login`/`logout`, using an API
  key instead (gitignored `settings.local.json` `env`, or a `remoteEnv`
  pass-through from the host; an env key wins over a sign-in — verified),
  and Bedrock/Vertex/gateway setups with the firewall step they need.
- **Two more per-project "baton" lines in CLAUDE.md: `Harness:` and
  `STATUS.md:`.** `/init` asked whether to keep the harness local and whether
  STATUS.md is public, then recorded neither — so a later session (or
  `/remember`) had no way to know and promised sharing that didn't exist
  downstream. Like `Commit policy:`/`Testing policy:`, `/init` now writes
  `- Harness: committed | local (this repo).` and `- STATUS.md: private |
  public (this repo).`, skips the ask when the line exists, and
  Preference Persistence, `/remember` and `/status` read the line first
  (falling back to `git check-ignore` / the file's location). `sync-harness.sh`
  strips both lines on install so an adopting project is asked fresh.
- **`sync-harness.sh` no longer clobbers the container name.** Overwriting
  `devcontainer.json` in refresh mode carries the target's `"name"` and
  `CLAUDE_SHORTCUT_FLAGS` into the new file (the two single-value,
  always-per-project fields); a target that differs from upstream only in
  those two — or in formatting, since the editor's Prettier folds `runArgs`
  onto one line — is reported in sync instead of re-asked every run, and the
  diff shown for a real change is against upstream with your name and flags
  already in place, so the name line no longer appears as a change. A copy
  that predates the flags key syncs cleanly too. Install and
  `--replace` ask for the container name up front (default: the directory
  name, or the previous name in replace mode) and write it, so `/init` has
  nothing left to rename. Plain awk/sed, so it works on a macOS host.
  Prompts end their own line when input is piped.
- **Native modules under `ignore-scripts=true`: the recipe that actually
  works, and a sync warning for base-image bumps.** A downstream copy hit
  525/997 failing tests after the `node:20` → `node:22` image bump:
  better-sqlite3's binding was built for Node 20, `npm rebuild` no-op'd under
  `.npmrc`'s `ignore-scripts=true`, and npm 12's allowScripts gate blocked
  the old `--ignore-scripts=false` escape hatch too. Verified on npm 12:
  approve the package once (`npm install-scripts approve <pkg>`), then a bare
  `npm rebuild --ignore-scripts=false` builds exactly the approved packages
  (unapproved stay blocked) — and this recurs after every `npm ci`, because
  `ignore-scripts=true` skips postinstall on install, so STACKS.md now says
  to keep it as a `build:native` script run after installs. `sync-harness.sh`
  prints `BASE_IMAGE_CHANGED` when a Dockerfile splice or overwrite changes
  the `FROM` line, pointing at that recipe. The overhaul's migration note
  used to say "may need `npm rebuild`", which is the silent no-op; corrected.
- **Firewall allowlist is a data file: `.devcontainer/allowed-domains.txt`.**
  `init-firewall.sh` no longer carries the `allowed_domains` array; it reads
  the list from `/etc/init-firewall/allowed-domains.txt`, which the Dockerfile
  bakes in next to the script (still root-owned, still rebuild-to-change, so
  the running container can't widen its own egress). One domain per line,
  `#` comments, and a line that isn't a bare hostname fails the start with
  its line number instead of a silent no-op. Motivation: the script is now
  pure harness logic that `sync-harness.sh` mirrors, and only the small
  per-project domain file stays ask-first — before, a project with custom
  domains had to choose between losing them and missing upstream firewall
  fixes. All docs (README, STACKS.md, `/init`, `.claude/README.md` §7) point
  at the data file now. **Migration for existing copies:** move your custom
  domains from the array into the new file (the sync writes it if missing,
  or offers it as `allowed-domains.txt.upstream`), then rebuild.
- **Prompt: timestamp, and no more boxes.** The zsh right prompt shows
  `HH:MM:SS` when each prompt is drawn (powerlevel10k `time` segment), and
  the Nerd Font glyphs (boxes unless the host terminal has a Nerd Font,
  something the image can't arrange) are gone: `POWERLEVEL9K_MODE=compatible`
  plus empty segment separators, since even compatible mode's `⮀` is missing
  from many fonts and the coloured backgrounds already delimit segments. Both appended to `.zshrc`
  after zsh-in-docker's block, because its `-a` lines land before oh-my-zsh
  and its own `POWERLEVEL9K_*` defaults, which would otherwise win.
- **Shell shortcuts + history seeding: `.devcontainer/claude-harness.zsh`.**
  Baked into the image and sourced from `.zshrc`: `cc` (new session), `ccc`
  (`--continue`), `ccr` (`--resume`), `ccw <name> [base]` (session in a
  fresh worktree; creates it from the chosen base — prompted from the
  default branch, `dev`/`develop` if present, and the current branch — then
  hands it to `claude --worktree`, which reuses an existing worktree of that
  name and keeps its exit-time cleanup), and `cc-help`. All append
  `CLAUDE_SHORTCUT_FLAGS`, a new `containerEnv` knob in `devcontainer.json`
  (per project, ask-first in sync; empty by default) — typically the
  skip-permissions flag, deliberately bound to the container rather than to
  `settings.json`, which would also apply to a host session in the same
  repo with no firewall behind it. The full commands, flags included, are
  seeded into `/commandhistory/.zsh_history` on the first interactive shell
  per volume (idempotent; the stamp file records the flags, so changing them
  re-seeds), so Ctrl-R finds them after a rebuild instead of a trip through
  `--help`. Mirrored by `sync-harness.sh`. `/init` now asks once whether
  the shortcuts should skip permission prompts (recommended in the
  container) and sets the knob — or, if the permission system refuses to
  write that flag, hands the user the one-line edit.
- **Dockerfile `# ==== PROJECT LAYERS ====` marker + splicing sync.** The
  boilerplate Dockerfile ends with a marker line; project-specific layers
  (stack toolchains, per STACKS.md) go below it. `sync-harness.sh` now
  replaces everything above the marker with the boilerplate's version and
  keeps everything below, so fixes like the npm-12 install change land in
  downstream repos without a hand merge. A target Dockerfile that predates
  the marker falls back to the ask-first prompt with instructions to move its
  layers below the marker once.
- **`sync-harness.sh` ask-first prompts are three-way now:** `y` overwrite,
  `N` keep (default), `u` keep *and* write the boilerplate version beside the
  file as `<file>.upstream` for a hand merge. Diffs are shown in full (the
  old 60-line cap hid exactly the hunk you needed to see in a Dockerfile).
- **Worktree docs now lead with Claude Code's built-in support.** §4 of
  `.claude/README.md` (and the CLAUDE.md pointer) read as if you had to
  `git worktree add` by hand; in fact `claude --worktree <name>` starts a
  session in a fresh worktree, `EnterWorktree` does it mid-session, and
  subagents get `isolation: "worktree"`. All default to `.claude/worktrees/`
  inside the repo (verified against the current CLI), which is exactly what
  the dev container needs — and which Claude Code does *not* gitignore for
  you, so `.gitignore` now lists it alongside the older `.worktrees/`. Also
  notes `.worktreeinclude` for copying `.env`-style files into each one.
- **`update-status` skill reconciles on every run and takes arguments.**
  Downstream repos accumulated shipped features in STATUS.md's In Progress
  section whenever the skill didn't fire at completion (other sessions, hand
  commits, `/clear` mid-task). The skill now checks each In Progress item
  against `git log` since the file's "Last updated" date and the CHANGELOG
  before doing anything else, and evicts what already landed. It also
  documents its argument slot: `/update-status done: X`, `start: Y`,
  `blocked: Z — needs …`, `backlog: …`, `reconcile`, or plain prose.
- Git-worktree guidance for parallel agents: new `.claude/README.md` §4
  subsection "Parallel work: git worktrees", a `.worktrees/` entry in
  `.gitignore`, and a lean pointer in `.claude/CLAUDE.md`. Subagents share one
  working tree, so concurrent edits need isolation; the docs cover the
  preferred automatic path (`isolation: "worktree"`) and the manual
  `git worktree` commands, and make the dev-container constraint explicit —
  worktrees must live under `.worktrees/` inside `/workspace` (the only bind
  mount), never a `../sibling` dir, which `git worktree add`'s tutorial
  default would create invisibly to the container. Also notes what worktrees
  don't share (deps, build output) and the checked-out-branch lock.
- `.claude/hooks/socket_scan.py` — a second `PreToolUse` (matcher `Bash`) hook
  that routes package installs through [Socket](https://socket.dev)'s scanner.
  Socket has no automatic trigger of its own: the `socket npm|npx|pnpm|yarn`
  wrappers audit and then hand off, but a plain `npm install` sails past them.
  The hook blocks the unwrapped form and tells Claude to re-run the wrapped
  one. **Inert unless opted into** — it no-ops unless a `socket` binary is on
  PATH *and* `SOCKET_CLI_API_TOKEN`/`SOCKET_SECURITY_API_KEY` is set, so the
  boilerplate ships with installs behaving exactly as before; `SOCKET_HOOK=off`
  disables it even when configured. Deliberate scope limits, documented in the
  hook: only the four managers Socket wraps (`cargo add`/`pip install`/`go get`
  have no wrapper), and only commands Claude runs through the Bash tool — a
  `git pull` that changes a lockfile is a CI concern, not a wrapper one. Has
  its own small tokenizer rather than importing `block_destructive.py`'s, so
  neither hook can break the other. Fails open on internal error, logging to
  `.claude/logs/hook_errors.log`. `Bash(socket:*)` added to the permissions
  allowlist so the suggested re-run doesn't then prompt.
- `/init` now asks whether to enable Socket scanning, for npm/pnpm/yarn
  projects only. It asks rather than installs because Socket needs an API
  token and uploads the dependency manifest to a third party. On yes it walks
  all four steps: global install, token into the **gitignored**
  `.claude/settings.local.json` (never a committed file), uncommenting the
  firewall domains, and the container rebuild that makes them take effect.
- `.devcontainer/STACKS.md` §"Active scanning (Socket)" — documents
  [Socket](https://socket.dev) as the opt-in *detective* counterpart to the
  passive gates already in §Supply-chain hardening (age rule, no install
  scripts, lockfiles): it analyzes what a package's code actually does, so a
  malicious release is caught before a CVE exists. Investigated rather than
  installed, because three findings argue against baking it into the image:
  it's a **service, not a local scanner** (server-side analysis, needs
  `SOCKET_CLI_API_TOKEN`, uploads your manifest to a third party; ~1K
  scans/month free, free for qualifying OSS), the **container firewall blocks
  it** by default, and it's a 21 MB global npm install that most projects
  built on this boilerplate won't want. `init-firewall.sh` now carries a
  commented-out `api.socket.dev`/`socket.dev` block so enabling it is
  uncomment-and-rebuild rather than research-from-scratch. Also records that
  Socket is **not npm-only** despite the reputation (PyPI, Go, Maven/Gradle,
  Cargo, NuGet, RubyGems, Composer), while its CLI *is* npm-distributed — so
  a Rust- or Go-only project still pulls Node in to run it. The published
  tarball has no install scripts, so it coexists with the repo's
  `ignore-scripts=true`. Carves out an explicit **exemption for `socket`
  itself from the 7-day age gate** — a scanner's detection rules ship in its
  releases, so a cooldown would hold back precisely the update that
  recognizes the current attack; gives the exclude syntax for pnpm
  (`minimumReleaseAgeExclude`), Dependabot (`cooldown.exclude`, which beats
  `include`) and Renovate (`minimumReleaseAge: null` in a package rule).
- Status line showing account rate-limit usage
  (`.claude/scripts/usage-statusline.sh` + a `statusLine` entry in
  `.claude/settings.json`) — prints the 5-hour and 7-day usage windows with
  each window's reset time in local time, e.g.
  `5h 23% · resets 17:00 │ 7d 41% · resets Thu 17:00`. Costs **no tokens**:
  status lines run locally and never enter the model context (unlike
  `SessionStart`/`UserPromptSubmit` hooks, whose stdout is injected). The data
  comes from `rate_limits.{five_hour,seven_day}.{used_percentage,resets_at}`
  on the status-line stdin JSON, which only the status line receives — a
  regular hook can't see it. Present for Claude.ai Pro/Max after the first
  API response; before that, and on API-key auth, it falls back to context
  usage. Timestamps are formatted with `date` rather than jq's
  `strflocaltime` (the container ships jq 1.6, which lacks it). Timezone is
  read from `$TZ` so the shared script hardcodes nobody's zone — set it
  per-machine in the gitignored `.claude/settings.local.json`
  (`"env": { "TZ": "Area/City" }`) or via the host `TZ` the devcontainer
  already forwards.
- `.claude/README.md` §8 "Boilerplate detection & lifecycle" — documents how
  the harness tells the boilerplate's own dev repo apart from a copy made
  from it, which was previously implicit across three files. Covers the two
  signals and why one ships and one doesn't (the **committed** container name
  `"Claude Boilerplate Repo"`, inherited by every copy as the durable "not set
  up yet" flag, vs. the **gitignored** `.boilerplate-dev` marker that clones
  never receive, identifying the origin), a table of the three consumers
  (`first-run-check.sh`, `new-project.sh`, `/init`) with their behaviour with
  and without the marker, and the flows including the edge cases: a fresh
  clone of the dev repo (marker is gitignored, so it must be re-created with
  `touch .boilerplate-dev` — the design's one rough edge), copies made without
  `new-project.sh` (degit / "Use this template" / manual), copies where nobody
  renames the devcontainer (the nudge persists by design), and harness
  installs into an existing codebase. `/init` step 0 now notes that its
  `.boilerplate-dev` branch is normally unreachable but is the only guard
  stopping a stray `/init` from renaming the container and silently breaking
  first-run detection downstream.
- `PreToolUse` guard hook (`.claude/hooks/block_destructive.py`) — the deny
  list is prefix-matched, so `rm -fr`, `rm -r -f`, and `git push -f` slipped
  past it. The hook tokenizes each Bash command (quote-aware, works in every
  permission mode incl. bypassPermissions) and blocks destructive intent in any
  spelling: recursive+force `rm` at protected paths, force-pushes to
  main/master, `git reset --hard`, `git clean -f`, destructive SQL via DB
  clients, `dd` to block devices, `mkfs`. Fails open on internal errors but
  logs them to `.claude/logs/hook_errors.log`.
- `/socratic` command — question instead of answer, on request. Default mode
  stress-tests a design/decision (assumptions, failure modes, discarded
  alternatives, one question at a time, no solutions until asked);
  `/socratic teach` tutors the user toward their own answer. Deliberately a
  command, not a skill: only the user knows when they want to be questioned
  instead of answered, so it must never auto-fire — and commands cost no
  always-on tokens.
- `scripts/sync-harness.sh` — installs this repo's harness into an existing
  codebase, or refreshes a sibling project's stale copy (run from the **host**;
  a dev container can't see sibling dirs). **Install mode** (target has no
  `.claude/`; a target directory that doesn't exist yet is created, so the
  script also bootstraps a brand-new project dir): one confirmation, then
  copies `.claude/` + `.devcontainer/` and
  nothing else — `.git`, code, README untouched — stripping this repo's
  recorded commit/testing-policy lines from the copied CLAUDE.md so `/init`
  asks the adopting project fresh; ends with next steps (reopen in container,
  run `/init` to gap-fill). **Replace mode** (`--replace`) swaps out an
  unwanted existing harness (foreign/hand-rolled, or conventions worth
  abandoning): backs up the target's `.claude/` + `.devcontainer/` to a
  timestamped tar.gz at the project root, removes them, then proceeds as a
  fresh install — overwriting sloppy recorded policies wholesale (for a
  single file, refresh mode's diff prompt already suffices). **Refresh
  mode** mirrors the pure-harness dirs (`.claude/{commands,skills,agents,
  hooks,scripts}`, `.claude/README.md`, `.devcontainer/STACKS.md`), listing
  and confirming any deletions of target-only files; files that usually carry
  per-project edits (`init-firewall.sh` custom domains, `devcontainer.json`
  name/features, `Dockerfile` toolchains, `CLAUDE.md` policies,
  `settings.json` permissions) get a diff and an overwrite prompt, defaulting
  to keep. Never touches `settings.local.json`, logs, or `_planning/`. No
  rsync dependency (tar/find/comm) so it runs on a stock macOS host.
- `.devcontainer/STACKS.md` — per-stack recipes (Python, Go, Rust, Java, Ruby)
  for making the Node-first container serve other stacks: toolchain install
  (build time, firewall-exempt), the *exact* firewall domains (package managers
  need an index host **and** a download host — missing the second hangs
  installs silently, e.g. `pypi.org` without `files.pythonhosted.org`), a
  rebuild, and an end-to-end verification install. Outcome of the 2026-07-07
  stack-agnosticism review, which established empirically that the container
  was Node-only in practice (no pip/ensurepip; pypi.org and even
  deb.debian.org firewalled) while the docs claimed four-stack support.
  Automation of the recipe via `/init` is spec'd in the backlog, deferred
  until a real non-Node project exists to test against.
- `/dev` accepts a port (`/dev 5173`): explicit argument > recorded
  `Dev port:` line in the project CLAUDE.md > stack detection. The first
  successful run on an explicitly requested port records it as that one-liner
  (the `Commit policy:` pattern), making it the default for future runs;
  detected/default ports are never recorded. The port is passed via the dev
  command's own flag, not by editing config files.
- README's Getting Started now has two explicit paths: **A** — new project
  seeded from this repo (detach via `new-project.sh`, then `/init`); **B** —
  existing codebase adopts the harness via `sync-harness.sh` install mode,
  with a warning not to copy the whole repo (README/LICENSE/git history would
  collide). `/init` step 0 recognizes the adopted case (no `.boilerplate-dev`,
  no `new-project.sh`, real code + history present): nothing to detach, the
  run is pure gap-filling.
- Honest stack claim: README now distinguishes the stack-agnostic **harness**
  from the Node-first **container** and links STACKS.md; `/init` warns when it
  detects a non-Node stack inside the container instead of scaffolding into a
  dead end; `init-firewall.sh`'s allowlist is now a commented, grouped
  `allowed_domains` array (harness / Node / VS Code / additional stacks) noting
  that edits require a rebuild because the image bakes the script in.
- README's Dev Container section now states the platform limit up front: dev
  containers are Linux, so native iOS/macOS work (Xcode, simulators, signing)
  can't happen inside one — use the `.claude/` harness on the Mac host instead
  (it's portable; only the container's isolation/firewall is lost).
- Resolved the TDD-vs-CLAUDE.md contradiction with a **per-project testing
  policy**, mirroring the commit policy: `Testing policy: on-request |
  tests-with-features | tdd`, asked once (also by `/init`) and recorded as a
  CLAUDE.md one-liner. The vendored `test-driven-development` skill now fires
  only under the `tdd` policy or on explicit request instead of on every
  feature/bugfix; CLAUDE.md's blanket "don't write new tests unless asked"
  became the `on-request` option (and this repo's recorded policy).
  `using-superpowers` was toned down: "invoke a clearly relevant skill before
  starting, user instructions always win" replaces upstream's "1% chance →
  ABSOLUTELY MUST invoke before ANY response" dispatch rule, red-flags table,
  and brainstorm-before-plan-mode push, which kept dragging rigid skills into
  tasks that hadn't opted in. Both modifications documented in ATTRIBUTION.md.
- `status-staleness-check.sh` (SessionStart) now has a second, sharper check:
  `STATUS_DRIFT` fires when In Progress is non-empty **and** commits have landed
  since STATUS.md was last modified — the signature of "finished but never
  cleared" — so it flags the very next session instead of waiting out the 7-day
  staleness window. `save-context.sh` (PreCompact) now *replaces* its previous
  compaction marker instead of appending, so markers no longer accumulate in
  STATUS.md.
- Subagents: `review-via-haiku`/`review-via-sonnet` (byte-identical except the
  `model:` line) merged into one `review-diff` agent — Haiku by default, with
  the Agent tool's per-invocation `model` override for a deeper Sonnet pass.
  New `implement-scoped` agent (Sonnet, override to Haiku for mechanical edits)
  implements precisely specced, self-contained changes: runs lint/tests on what
  it touched, returns a diffstat plus what it verified, stops and asks instead
  of guessing when the spec is ambiguous.
- Deny list: added the common variants (`rm -fr`, `git push -f`) as free
  tripwires; dropped `Bash(drop table:*)`, which could never match (SQL goes
  through a client binary, not a bash prefix — the hook covers it now).
- Project-state commands `/update-status`, `/log`, `/status`, `/backlog` are now
  **skills** (`.claude/skills/<name>/SKILL.md`) so Claude invokes them itself when
  a work item starts, completes, or blocks — fixes finished items lingering in
  STATUS.md because nobody typed the command. Still invocable by name. The
  `update-status` skill also cleans up PreCompact `<!-- context compacted -->`
  markers, and CLAUDE.md now ties state upkeep to milestone commits ("a milestone
  commit isn't complete until STATUS.md/CHANGELOG reflect it").
- Subagent log: zero-token relic rows are gone. The hook no longer logs
  interim SubagentStop events (parent polling a still-running agent — no usage
  data, pure noise), while an *unreadable* transcript still logs as zeros on
  purpose, since a streak of those is what exposed the 45b06df payload-field
  regression. `subagent_summary.py --prune` rewrites the log to drop relics
  from older hook versions (30 removed here); its docstring documents both
  causes.
- Subagent log/summary: the misleading `total_tokens` field (really just
  uncached input + output — it excluded cache reads/writes, the bulk of most
  runs' volume and ~2/3 of their cost) is renamed to `fresh_tokens`;
  `subagent_summary.py` reads both names, relabels the column "Fresh", and
  prints a short explainer of the per-turn cache mechanics and pricing
  multipliers so the numbers can't be misread as totals.

### Fixed

- **`agent-sandbox-recreate` and `agent-sandbox-rebuild` ask before ending
  a live session.** When Claude Code is still running in the container,
  they say that removing it ends the session and wait for a yes (default
  No); `claude --continue` resumes the conversation afterwards. When the
  read-only `.git/config` mount is missing, `agent-sandbox` now names the
  usual cause: a host git command (`git init`, `git remote add`,
  `push -u`, `git config`) rewrote the file, which detaches the mount.
  Reinstall agent-sandbox.zsh (1.7.1) with
  `scripts/sync-harness.sh --install-shell`.
- **`agent-sandbox` shells show UTF-8 instead of `_`.** `docker exec`
  started tmux and zsh with no locale and `TERM=xterm`, so the tmux client
  replaced every non-ASCII character with `_`. `agent-sandbox` now passes
  `LANG=C.UTF-8`, `TERM=xterm-256color` and the host's `COLORTERM`.
  `sync-harness.sh --install-shell` now reminds you that already open shells
  keep the old functions until you `source` the file or open a new tab.
- **`agent-sandbox` refuses to attach when a read-only mount is missing
  inside the container.** Docker Desktop was seen to drop the read-only
  `.git/config` mount on a container restart while `docker inspect` still
  listed it, which left `.git/config` writable from inside: an agent could
  set `core.fsmonitor` or `core.hooksPath` and have the host's git or VS
  Code run it. Every normal-mode attach now reads the container's own
  `/proc/1/mountinfo` and refuses, pointing at `agent-sandbox-recreate`,
  when `.devcontainer`, `.vscode`, `.git/hooks`, `.git/config`,
  `.git/commondir` or a `.git/modules/**/config` is not mounted or mounted
  writable. `agent-sandbox.zsh` is now version 1.6.0 (the UTF-8 fix
  had shipped without a version change, so the installed copy reported
  1.5.0 whether it had the fix or not).
- A malformed line in `.devcontainer/allowed-domains.txt` now stops
  `agent-sandbox`, `agent-sandbox-rebuild` and VS Code's "Reopen in
  Container" before the image build, naming the line. Before, the build
  ran to the end and the firewall rejected the file at the first
  container start. agent-sandbox.zsh 1.7.2.
- **`/dev` no longer announces a host port it cannot know.** Inside the dev
  container the editor may forward container port 3000 to another host port,
  and nothing in the container can read which. `/dev`, CLAUDE.md, and README
  §7 now say so and hand URLs to `"$BROWSER"` (VS Code's `code --openExternal`
  helper), which resolves the forward and opens the real host URL. The status
  line suffixes the dev-server port with `(container)` there.
- **Two more host-executed git files are out of the agent's reach.** A
  registered submodule's `.git/modules/<name>/config` (read by the host's
  `git status`) is now mounted read-only per file, and `agent-sandbox` refuses to
  attach when a linked worktree's `.git/worktrees/<name>/commondir` holds
  anything but `../..` (git run inside that worktree on the host would
  follow it). `agent-sandbox` also reminds you to set `diff.ignoreSubmodules all`
  on the host whenever nested repositories are listed; that setting was
  verified to keep plain status, diff, log, fetch, grep, ls-files, stash,
  checkout, add, commit, push, gc and fsck from spawning git in nested
  repositories. It is a reporting setting, not a boundary: a command told
  to recurse, an IDE's repository detection or a git-aware prompt inside
  the directory still runs the nested repository's config.
  The `.git/commondir` placeholder check now requires exactly one byte, so
  a trailing newline is refused instead of being read as `.`.
- **`agent-sandbox.zsh` never runs git inside the project on the host, and detects
  the two bypasses of the read-only mounts.** A second review showed that `agent-sandbox-rebuild`'s
  review gate ran `git status` in the repo before anything was reviewed —
  after `agent-sandbox --setup`, where `.git/config` is writable, that call would
  have executed a planted `core.fsmonitor`. The gate now diffs against copies
  kept outside the repo (`~/.cache/agent-sandbox/<name>/`: `.devcontainer` from
  the last build; `.git/config` and `.git/hooks` from before a setup
  container) and asks; the only git call left is `git config --global`,
  run from `/`. `agent-sandbox` and the gate refuse when `.git/commondir` exists
  with anything but `.` (a one-file redirect of git's config and hooks past
  the read-only mounts) and warn about nested repositories (a submodule
  entry makes the host's `git status` read their config). Both bypasses
  are documented in `docs/SECURITY-MODEL.md` scenario 3 with the decisions
  still open: a read-only `commondir` placeholder, and a policy for nested
  repositories.
- **The two bypasses of the read-only mounts are closed on the sandbox path, and a failed
  first firewall start fails closed on the VS Code path.** `agent-sandbox` creates
  a `.git/commondir` placeholder holding `.` and mounts it read-only, so git
  cannot be redirected to another config and hooks directory from inside;
  `.vscode/` is mounted read-only too (created empty when missing), closing
  editor tasks that run on folder open. Nested git repositories must be
  listed in the new per-project `.devcontainer/agent-sandbox-nested-repos` (paths or
  globs, read on the host); `agent-sandbox` and the rebuild gate refuse while an
  unlisted one exists, since a submodule entry would make the host's git
  read its config. `init-firewall.sh` gains an exit trap: when a first
  start fails before any rule exists it applies a loopback-only DROP table
  (recovery is a container restart); a failed re-run keeps the previous
  rules, and `agent-sandbox` treats the fail-closed table as "not applied" and
  stops the container. A read-only `.claude/` mount was considered and
  deferred.
- Dev container image pins Oh My Zsh and Powerlevel10k to commits and
  turns off Oh My Zsh's update prompt. Before, every build ran Oh My
  Zsh's installer from `master` unverified, and answering the prompt
  pulled `master` into the running container.
- **Commands no longer write `.git/config` or assume `$BROWSER`.** With
  `.devcontainer/`, `.git/hooks/` and `.git/config` read-only under
  `agent-sandbox.zsh`: `/pr` pushes with `git push origin HEAD` (no `-u`) and passes
  `--head` to `gh pr create`; `ccw` adds worktrees with `--no-track`; `/init`
  probes whether `.devcontainer` is writable and otherwise emits the exact
  edits for the user to apply on the host (or says to run in `agent-sandbox
  --setup`); `/dev` prints the container port and the `docker port
  $AGENT_SANDBOX_CONTAINER_NAME <port>` command when `$BROWSER` is unset and points
  at `.devcontainer/agent-sandbox-ports`. `claude-harness.zsh`'s header no longer
  claims "no host access" and `cc-help` describes what a firewall re-run
  does.
- **`agent-sandbox` warns about an unfinished rebase, and the drift warning no
  longer tells you to run git on the host.** A third external review
  (2026-11-16) showed that a container can leave an interactive rebase
  stopped before an `exec` line; `git rebase --continue` on the host then
  runs it. `agent-sandbox`, the review gate and `.devcontainer/initialize.sh`
  now warn (without blocking, without running git) when `.git/rebase-merge`,
  `.git/rebase-apply` or `.git/sequencer` exists, also under
  `.git/worktrees/*/`. The drift warning, the script header, the README and
  `/init` point at `agent-sandbox-rebuild`, which shows the `.devcontainer`
  diff without git, instead of `git diff -- .devcontainer`.
  `docs/SECURITY-MODEL.md` scenario 3 documents the rebase case with the
  rule "abort a rebase you did not start, never continue it", records as an
  accepted residual risk that nested repositories and rebases are detected
  only at attach and in the gate, and corrects the `diff.ignoreSubmodules`
  note: `git add .`/`-A`/`-u` and a `.gitmodules` entry with `ignore = none`
  are not covered by it. The script's messages no
  longer present that setting as a remedy.
- **No more intermittent "detected dubious ownership" from git in the
  agent-sandbox container.** The image marks `/workspace` as a safe git
  directory in the root-owned `/etc/gitconfig`; on Docker Desktop's
  virtiofs a bind-mounted file can briefly report another owner, and only
  VS Code's Dev Containers extension set this exception before. Needs
  `agent-sandbox-rebuild`.
- Dev container image installs Debian's pending security fixes
  (`apt-get upgrade` on bookworm) at build time, and the security scan
  ignores kernel-header CVEs and npm's bundled tar 7.x (until 2027-02-15),
  neither of which the image can fix. Findings now also print to the job
  log.
- **`sync-harness.sh` no longer overwrites edited files without asking.**
  `.claude/README.md`, `STACKS.md`, `init-firewall.sh`, `initialize.sh` and
  `claude-harness.zsh` were replaced whenever they differed; they now follow
  the mirrored-directory rule (an unedited old copy updates silently, an
  edited one shows its diff and asks). The Dockerfile is replaced above the
  `PROJECT LAYERS` line silently only when that section matches a past
  boilerplate version; layers added above the line (e.g. a Playwright
  install) now trigger a prompt instead of being dropped. Every prompt opens
  with a header naming the file and its diff size, plus a legend for the
  `-`/`+` sides.
- **`sync-harness.sh` asks before every change it makes in a project.**
  Updates to unedited older harness files, the Dockerfile's section above
  the `PROJECT LAYERS` marker, new files, renames, the `CUSTOM.md` stub,
  moving per-project lines out of `CLAUDE.md`, and the recorded
  `.claude/HARNESS_VERSION` used to happen without a question; each now
  shows its diff (or the start of a new file) and asks, default No.
  Answering No to everything leaves the project unchanged. A fresh install
  still asks once for creating files that do not exist yet. Executable
  bits now follow the committed mode, so Markdown files are no longer made
  executable in projects synced from a macOS checkout.
- Git worktrees get the harness even when `.claude/` is gitignored: a root
  `.worktreeinclude` allowlists CLAUDE.md, settings.json, hooks, skills,
  commands, agents and scripts for Claude Code to copy into every worktree
  it creates. Before, a `Harness: local` project's worktrees ran with no
  instructions, hooks, status line, or permissions. Explicit list rather than
  `.claude/`, which would also copy nested worktrees and logs (negation
  patterns are ignored). `sync-harness.sh` carries it as an ask-first file.
- **`/init` merges required entries into an existing `.gitignore`** instead
  of skipping when the file already exists (2026-07-06, commit 2e39b0c;
  recorded late — it had only lived as a "(b) done" note in STATUS.md).
- **CLAUDE.md no longer orders a second copy of the queue.** Project State
  said STATUS.md's Backlog is "the only queue … never copied", then fifteen
  lines later told every Plan Mode exit to save a plan "with checkboxed
  steps" — a queue. Downstream (LibreSesh, 2026-09-04) that produced a plan
  retired with 28 open boxes, 25 of them describing work that had shipped,
  tested and committed; it read as a credible backlog and was believed, and
  one genuinely outstanding item existed nowhere else. Now: a plan records the
  approach and decisions (what was rejected and why, what was measured — what
  `git log` can't reconstruct); checkboxes are a scratchpad during execution;
  when work pauses the remainder moves to STATUS.md; a plan that goes quiet
  with boxes open gets retired. Git Conventions gets the companion rule (a
  plan moves in the commit step with decisions, not a progress bar), `/plans`
  treats progress counts as a hint and offers to retire stale plans, and a new
  `plan-staleness-check.sh` SessionStart hook prints `PLAN_DRIFT` for an open
  plan with ≥3 commits landed since its last update (skips finished, dirty,
  and never-committed plans; `PLAN_STALE_COMMITS` tunes the threshold). The
  hook is the backstop, not the fix.
- **Docs stop promising that `.claude/` is shared when a project chose to
  keep it local.** Preference Persistence and `/remember` said `/workspace`
  is version-controlled "for `.claude/`", and `/remember`'s table offered a
  "shared/committed" `settings.json` — false in any project that took
  `/init`'s "keep the harness local" option, which gitignores the whole
  directory (upstream itself tracks it). Both now check for that case
  (`git check-ignore -q .claude/CLAUDE.md`) and say plainly that everything
  under `.claude/` is then host-local; `/init`'s option spells out the
  consequence before you pick it. The blanket ignore stays as the local
  option on purpose — a partial ignore that committed CLAUDE.md, hooks and
  skills would defeat the reason people choose it (a public repo).
- **Dev container overhaul** (`.devcontainer/Dockerfile` + `devcontainer.json`),
  from a debugging handover on a downstream copy; every fix was verified
  against observed failures there:
  - **Claude Code install now survives this repo's own hardening.** The
    root `.npmrc` sets `ignore-scripts=true`, which npm applies even to `-g`
    installs run from `/workspace` — so the CC wrapper installed but the
    platform-native binary (delivered as an optional dep, linked by
    postinstall) didn't, and `claude` failed only at runtime. The install now
    passes `--include=optional --allow-scripts=@anthropic-ai/claude-code
    --ignore-scripts=false` and runs `claude --version` in the same layer,
    turning that into a build failure. The `--allow-scripts` flag is the
    load-bearing one: the Dockerfile upgrades to `npm@latest`, and npm ≥ 12
    blocks every lifecycle script not named in `allowScripts` — a first cut
    with only `--ignore-scripts=false` built fine on npm 10 and broke the
    next rebuild on npm 12 ("native binary not installed"). Verified
    empirically against npm 12.0.2: `--ignore-scripts=false` alone fails,
    `--allow-scripts` succeeds, also from `/workspace` under the `.npmrc`.
    `DISABLE_AUTOUPDATER=1` is set for the same reason: even a *successful*
    autoupdate runs from `/workspace` where the `.npmrc` applies, stripping
    the native binary again — updates now happen only on rebuild, where
    failure is visible. `CLAUDE_CODE_VERSION` stays `latest` by choice: each
    rebuild snapshots the newest release, frozen between rebuilds (pin
    exactly via the `devcontainer.json` build arg, which overrides the
    Dockerfile default).
  - **zsh history persistence actually works now.** The old layer assigned a
    `SNIPPET` variable it never wrote anywhere, and used `PROMPT_COMMAND` +
    `.bash_history` — both bash-only, in a container whose default shell is
    zsh. The mounted history volume stayed empty on every project. Now:
    `HISTFILE=/commandhistory/.zsh_history` + `INC_APPEND_HISTORY`/
    `SHARE_HISTORY` via zsh-in-docker.
  - **Remote downloads are sha256-pinned.** `zsh-in-docker.sh` was piped
    straight into `sh` and the git-delta `.deb` installed unverified — the
    largest code-exec holes in an image otherwise built around supply-chain
    hardening. Both now download-verify-execute against hashes recorded in
    the Dockerfile (per-arch for the .deb; unknown arch fails the build).
    Trust-on-first-use: the hashes were computed from our own downloads
    (2026-09-04), so confirm once against the upstream releases.
  - **Base image `node:20` (EOL) → `node:22-bookworm`**, distro pinned
    because the apt package list depends on the Debian release. Existing
    projects have native modules (better-sqlite3 and friends) built for the
    old Node and must rebuild them — and under this repo's `.npmrc` a plain
    `npm rebuild` is a silent no-op; the working recipe is in STACKS.md
    §Supply-chain hardening → npm → Native modules (approve once, then
    `npm rebuild --ignore-scripts=false` after every install).
  - **Invalid `TZ` now fails the build** instead of silently running UTC.
    This caught a real one: the fallback had been set to `Etc/Berlin`, which
    is not a zoneinfo name — fixed to `Europe/Berlin` in `devcontainer.json`.
  - Smaller: npm self-upgrade added (as root, *before* `NPM_CONFIG_PREFIX`,
    else two npms shadow each other), `chown` scoped to `npm-global` instead
    of all of `/usr/local/share`, redundant `sudo` dropped from the delta
    layer, `curl`/`wget`/`ca-certificates` installed explicitly.
  - **Migration for existing copies** (they hold *snapshots* of
    `.devcontainer/`, so fixing upstream repairs nothing on disk): re-sync or
    hand-apply the above, then rebuild. `sync-harness.sh` treats the
    Dockerfile as ask-first, so a copy with its own stack layers should
    answer **n** and hand-apply just the install `RUN` line (the three
    flags above); a copy with an unmodified Dockerfile can answer **y**. If a broken autoupdate already
    bricked `claude` (symptoms: `permission denied: claude`, then "native
    binary not installed", then `ENOTEMPTY` on reinstall):
    `rm -rf "$(npm prefix -g)/lib/node_modules/@anthropic-ai/claude-code" "$(npm prefix -g)/lib/node_modules/@anthropic-ai/.claude-code-"*`
    then `npm install -g @anthropic-ai/claude-code --include=optional --allow-scripts=@anthropic-ai/claude-code --ignore-scripts=false`.
  - **STACKS.md npm recipe updated for npm ≥ 12**: `npm rebuild <pkg>
    --ignore-scripts=false` alone no longer runs a blocked postinstall;
    approve the package first with `npm install-scripts approve <pkg>`
    (writes `allowScripts` into `package.json`), then rebuild.
- **`/dev` no longer spawns duplicate servers.** It had no idempotency check —
  every invocation launched fresh, so re-runs (or the model "verifying" after
  an edit) piled up servers dying on "port in use", the observed
  new-server-every-few-seconds loop. New step 2: probe the port and existing
  background tasks first; reuse a running server (hot reload makes restarts
  unnecessary for code edits); if the port is held by something else, ask —
  never auto-pick a port or retry-launch in a loop. Also documented in
  `.claude/README.md` §7: never add `appPort`/`-p` alongside dynamic
  forwarding (Docker treats `3000:3000` and `0.0.0.0:3000:3000` as distinct
  mappings, so the container conflicts with *itself*, with an empty `lsof` as
  the tell), and a failing `init-firewall.sh` blocks readiness via
  `waitFor: postStartCommand` — a distinct "won't start" cause.
- `/init` no longer skips an existing `.gitignore` wholesale — the universal
  security/planning entries (`.env*`, `*.pem`, `*.key`, transcripts backup,
  the private-by-default `_planning/STATUS.md`) are now *ensured*: missing
  ones are appended under an `# Added by /init` header, equivalent existing
  patterns count as present, and nothing already there is touched. Stack
  entries (`node_modules/` etc.) are still only written on fresh creation.
  (Item (b) of the 2026-07-04 dry-run findings; (a), (c), (d) remain in the
  backlog.)
- `.boilerplate-dev` marker (gitignored, so clones/copies never inherit it)
  identifies the boilerplate's own dev repo: `first-run-check.sh` stops nagging
  every session, `scripts/new-project.sh` refuses to detach (it would reset the
  dev repo's history), and `/init` skips the detach offer and the container
  rename (the default container name is the first-run detection signal and
  must keep shipping). Recreate after a fresh clone: `touch .boilerplate-dev`.
- Stale claim in `.claude/README.md` that the `PreCompact` hook "only does
  `echo`" — it has run a real save script for a while.
- The boilerplate's own `.gitignore` was missing the secret-file entries its
  own security rule and `/init` template mandate (`.env*`, `*.pem`, `*.key`,
  `credentials.json`, `Thumbs.db`) — found by dry-running `/init` against the
  repo. Added them.

### Removed

- `/deploy` command — it assumed deploys are local hosting-CLI runs (Vercel/
  Netlify-centric, no CI-driven path, no library publishing), would be blocked
  by the container's own firewall anyway, and its strongest signal (an explicit
  deploy script/target) was checked last. Removed rather than patched; a
  proper stack-agnostic rewrite is spec'd in the backlog.
- Stale plan `_planning/plans/2026-06-11-boilerplate-handoff.md` — its work
  shipped long ago but its checkboxes read 0/4 done, inviting a future session
  to redo it. The past lives in CHANGELOG.md and git history, not in plans.

## [0.3.0-alpha] - 2026-07-03

### Added

- `docs-updater` subagent (`.claude/agents/docs-updater.md`) — checks whether
  docs need updating by diffing against the last commit that touched them
  (not just the latest commit), and edits only if the change is user-facing;
  skips silently otherwise. `/docs` now tries it first before falling back to
  its manual checklist.
- `SubagentStop` hook (`.claude/hooks/log_subagent.py`) logs every subagent
  run — task, model, token usage, result summary — to
  `.claude/logs/subagents.jsonl` (gitignored: may contain tool output/secrets).
  `.claude/scripts/subagent_summary.py` tabulates the log by model and agent
  type to see where subagent usage is going.
- Bundled skills in `.claude/skills/`, vendored from Jesse Vincent's Superpowers
  collection (MIT, attribution in `.claude/skills/ATTRIBUTION.md`):
  `using-superpowers` (invoke a relevant skill before responding),
  `test-driven-development` (red-green-refactor), and `systematic-debugging`
  (root-cause-first). Only the Claude Code platform reference is vendored from
  `using-superpowers`; `/plugin install superpowers@…` gets the full upstream set.
  Surfaced in the root README and `/init`'s report — they auto-discover, no install.
- Two more vendored skills: `writing-plans` and `brainstorming`, **modified from
  upstream** — they _ask the user before starting_ (upstream auto-fires brainstorming
  and hard-gates all implementation until a design is approved), save to
  `_planning/plans/` and `_planning/specs/` instead of `docs/superpowers/`, and the
  browser-based "visual companion" is dropped (no host browser in the dev container).
  `/init` now scaffolds `_planning/specs/`; modifications documented in ATTRIBUTION.md.
- First-run onboarding: a `SessionStart` hook (`first-run-check.sh`) detects an
  un-detached boilerplate copy — by the dev container still carrying the default
  `"name": "Claude Boilerplate Repo"` — and reminds the user to run `/init`
  (which offers to remove the template README/LICENSE and reset git history).
  `/init` and `scripts/new-project.sh` rename the container to the project, which
  also turns the nudge off; the README advises renaming it.
- Docs: how to enter Plan Mode (Shift+Tab / `--permission-mode plan`) in the
  root README; a "slash commands vs. Skills vs. subagents" comparison in
  `.claude/README.md` §3.
- `scripts/new-project.sh` — one-shot detach script for new projects: renames
  README → BOILERPLATE.md, removes the boilerplate LICENSE, resets state files,
  re-inits git (default; `--keep-git` retains history), then deletes itself.
  `/init` offers to run it when the copy is still undetached.
- `/backup-memory` command — mirrors auto-memory (committed) and raw session
  transcripts (gitignored) into `_planning/` as a failsafe against Docker
  volume loss.
- Per-project commit policy: CLAUDE.md now asks once
  (on-request / milestones / periodic) and records the answer; `/init` asks
  during scaffolding. This repo: milestones.
- `.claude/README.md` — plain-language guide to the harness (hooks, subagents,
  commands, memory, state files); no prior Claude Code experience assumed.
- `explore` and `review` subagents (`.claude/agents/`) to keep heavy reading and
  diff review out of the main context window.
- Real `PreCompact` hook script (`.claude/hooks/save-context.sh`) that writes a
  timestamped marker to `STATUS.md` before auto-compaction.
- Root `README.md` describing the boilerplate and how to adopt it.
- Cross-stack permissions (Python, Rust, Go, Make, pnpm/yarn) in `settings.json`.
- `LICENSE` (MIT).
- Dev Container section in `README.md` explaining what dev containers are and
  documenting the firewall allowlist and container settings.

### Fixed

- Container-awareness for dev servers/ports: Claude now knows it runs in the
  dev container (new `CLAUDE.md` Runtime note), `/dev` binds `0.0.0.0`, runs the
  server in the background, and surfaces the forwarded URL instead of opening a
  browser; `devcontainer.json` documents the dynamic port-forward that lets
  parallel containers coexist; README §7 explains bind-mount vs volume and ports.
- Memory-location docs were contradictory: README/`/remember` implied a repo
  `memory/` folder, but live memory lives in
  `$CLAUDE_CONFIG_DIR/projects/<repo>/memory/` (a Docker volume in dev
  containers), with only the `_planning/memory-backup/` snapshot in the repo.
  Clarified across `.claude/README.md` and `/remember`. Also corrected §4's
  stale "ships no agents yet" note (`explore`/`review` do ship).

### Changed

- `subagent_summary.py` now reports all-time totals instead of a `--last`/`--all`
  windowed view (dropped both flags): the by-model, by-agent-type, and grand
  totals always cover every logged session. Added a "Last N individual
  invocations" table (default 10, `--invocations N` to change it) showing each
  run's timestamp, agent type, model, token breakdown, and cost, most recent
  first. Entries with no recorded token usage (e.g. interim SubagentStop
  events with `model: null`) are now skipped in totals and the invocation
  list, with a count of how many were skipped.
- Renamed the `explore` subagent to `explore-via-sonnet` and pinned it to the
  `sonnet` model (previously ran on the default model) — it's a read-only
  fan-out search agent, so the cheaper/faster model suits it. Updated
  references in `README.md`, `.claude/README.md`, and `CLAUDE.md`.
- CLAUDE.md now routes Superpowers plan/spec output to `_planning/plans/` and
  `_planning/specs/` instead of the plugin's default `docs/superpowers/` — so a
  downstream project that installs the full Superpowers plugin keeps planning docs
  in the boilerplate's `_planning/` convention.
- `/remember` (and CLAUDE.md's Preference Persistence) are now dev-container-aware:
  `~/.claude/` is a per-container volume there (lost on rebuild, not shared across
  projects), so "global" prefs now persist to the bind-mounted `/workspace` —
  permissions → `.claude/settings.local.json` (per-dev) or `.claude/settings.json`
  (shared), behavioral prefs → project `.claude/CLAUDE.md`. Host behavior unchanged.
- `/init` now asks whether to commit or gitignore the `.claude/` and
  `.devcontainer/` dirs before the first commit — committing shares the setup,
  but on a public repo it exposes your instructions/workflow/permissions.
- Clarified the "Be concise" communication rule so it isn't read as "never
  explain" — keep preamble short, but still explain longer shell commands.
- Reworked project-state files: **`_planning/STATUS.md` is now the single living
  state file** — In Progress + Blockers (now) and a `# Backlog` section (future,
  the only queue); `CHANGELOG.md` stays the past (and the public record). Items
  move between sections/files, never copied. The backlog was merged in from the
  former separate `_planning/backlog.md` to fight staleness: keeping the queue
  beside "In Progress" means you can't grab the next item without seeing (and
  fixing) what's stale.
- STATUS.md is now **gitignored by default** (private working state — your
  in-progress work and TODOs aren't pushed to a possibly-public remote); `/init`
  asks per-project whether to make it public instead.
- A `SessionStart` hook (`status-staleness-check.sh`) prints STATUS.md's age at the
  top of a session once its "Last updated" date is >7 days old (override with
  `STATUS_STALE_DAYS`); `/status` also flags it. `/backlog`, `/status`,
  `/update-status`, `/init`, the `PreCompact` save hook, and `scripts/new-project.sh`
  were all updated for the new location. Dropped STATUS.md's "Up Next"/"Recently
  Completed" sections; `/log` only asks about releases when the user hints at one.
  (One-tense split field-tested in shark-attack-atlas, 2026-06-11; consolidated and
  made private after STATUS.md kept going stale.)
- Trimmed `CLAUDE.md` ~47% (965 → 514 words); moved verbose procedures to `/init`
  and `.claude/README.md`, named the new subagents.
- Made `/cleanup`, `/dev`, `/deploy`, and `/init` stack-detecting instead of
  npm-only.
- Collapsed redundant `settings.json` rules (granular `git`/`npm run` entries
  already covered by `git:*` / `npm:*`).

### Fixed

- Corrupted `editor.formatOnSave` key in `.devcontainer/devcontainer.json` that
  made the file invalid JSON.
- `PreCompact` hook was a no-op `echo`; it now runs a real save script.

### Chore

- Initialized git and gitignored `.DS_Store` and `.claude/settings.local.json`
  (per-developer overrides, not part of the template).
