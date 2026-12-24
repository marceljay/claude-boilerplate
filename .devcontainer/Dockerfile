# syntax=docker/dockerfile:1

# Pin the distro, not just the Node major. node:22 alone can silently move to a
# newer Debian release and break the apt-get list below (package availability
# differs between releases). Node 20 is end-of-life — do not stay on it.
FROM node:22-bookworm

ARG TZ
ENV TZ="$TZ"

# Fail the build on an invalid timezone instead of silently falling back to UTC.
# ("Etc/Berlin" is not a zone; the correct name is "Europe/Berlin".)
RUN if [ -n "$TZ" ] && [ ! -f "/usr/share/zoneinfo/$TZ" ]; then \
      echo "ERROR: invalid TZ '$TZ' — use a zoneinfo name like Europe/Berlin"; exit 1; \
    fi

# Install basic development tools and iptables/ipset.
# curl/wget/ca-certificates are added explicitly rather than relied on
# implicitly from the base image.
# `apt-get upgrade` applies Debian's security fixes published after the base
# image was built (bookworm only: no release jumps, nothing removed);
# agent-sandbox-rebuild builds with --no-cache, so each rebuild re-runs it.
RUN export DEBIAN_FRONTEND=noninteractive && apt-get update && apt-get upgrade -y \
  && apt-get install -y --no-install-recommends \
  ca-certificates \
  curl \
  wget \
  less \
  git \
  procps \
  sudo \
  fzf \
  zsh \
  man-db \
  unzip \
  gnupg2 \
  gh \
  iptables \
  ipset \
  iproute2 \
  dnsutils \
  aggregate \
  jq \
  nano \
  vim \
  tmux \
  ripgrep \
  && apt-get clean && rm -rf /var/lib/apt/lists/*

# Upgrade npm as root BEFORE NPM_CONFIG_PREFIX is set. If this runs after the
# prefix change, npm installs a second copy of itself into the npm-global prefix
# and the two shadow each other on PATH.
RUN npm install -g npm@latest

ARG USERNAME=node

# Host uid/gid for the container user. Docker Desktop (macOS, Windows) maps
# bind-mount ownership onto the container user whatever its uid, so the
# defaults are fine there. Native Docker Engine on Linux does not: the repo
# appears with the HOST user's uid, and a `node` user at 1000 cannot write it
# when the host user is 1001. VS Code fixes this with updateRemoteUserUID;
# scripts/agent-sandbox.zsh passes the host's ids as these args on Linux. Renumbering
# happens before anything is created as $USERNAME.
ARG USER_UID=1000
ARG USER_GID=1000
RUN if [ "$USER_GID" != "$(id -g $USERNAME)" ]; then groupmod -g "$USER_GID" "$USERNAME"; fi && \
  if [ "$USER_UID" != "$(id -u $USERNAME)" ]; then usermod -u "$USER_UID" -g "$USER_GID" "$USERNAME"; fi && \
  chown -R "$USER_UID:$USER_GID" "/home/$USERNAME"

# Scope ownership to the npm prefix only — not all of /usr/local/share, which
# would take over man pages and other unrelated shared data.
RUN mkdir -p /usr/local/share/npm-global && \
  chown -R $USERNAME:$USERNAME /usr/local/share/npm-global

# Persist zsh history in the mounted /commandhistory volume. Note zsh, not
# bash: the container's default shell is zsh, and bash-only mechanisms
# (PROMPT_COMMAND, .bash_history) silently do nothing there. The HISTFILE
# export that makes this work is wired into .zshrc by zsh-in-docker below.
RUN mkdir -p /commandhistory && \
  touch /commandhistory/.zsh_history && \
  chown -R $USERNAME:$USERNAME /commandhistory

# Set `DEVCONTAINER` environment variable to help with orientation
ENV DEVCONTAINER=true

# Create workspace and config directories and set permissions
RUN mkdir -p /workspace /home/node/.claude && \
  chown -R $USERNAME:$USERNAME /workspace /home/node/.claude

WORKDIR /workspace

# git-delta, sha256-pinned per architecture. Bumping GIT_DELTA_VERSION means
# recomputing both hashes from the release assets (sha256sum on the .debs) —
# the build fails loudly until you do, which is the point. No `sudo` here —
# this layer already runs as root.
ARG GIT_DELTA_VERSION=0.18.2
ARG GIT_DELTA_SHA256_ARM64=937781aa7788e1510858743fff6c9a8b4a69fe0a22a7c8a69493e633227939a9
ARG GIT_DELTA_SHA256_AMD64=1658c7b61825d411b50734f34016101309e4b6e7f5799944cf8e4ac542cebd7f
RUN ARCH=$(dpkg --print-architecture) && \
  case "$ARCH" in \
    arm64) DELTA_SHA256="$GIT_DELTA_SHA256_ARM64" ;; \
    amd64) DELTA_SHA256="$GIT_DELTA_SHA256_AMD64" ;; \
    *) echo "ERROR: no recorded git-delta hash for arch '$ARCH'"; exit 1 ;; \
  esac && \
  wget -q "https://github.com/dandavison/delta/releases/download/${GIT_DELTA_VERSION}/git-delta_${GIT_DELTA_VERSION}_${ARCH}.deb" && \
  echo "$DELTA_SHA256  git-delta_${GIT_DELTA_VERSION}_${ARCH}.deb" | sha256sum -c - && \
  dpkg -i "git-delta_${GIT_DELTA_VERSION}_${ARCH}.deb" && \
  rm "git-delta_${GIT_DELTA_VERSION}_${ARCH}.deb"

# Neovim for the no-VS-Code path (scripts/agent-sandbox.zsh + tmux). Debian
# bookworm ships 0.7, too old for the built-in LSP/treesitter defaults, so
# take the upstream release tarball, sha256-pinned per architecture like
# git-delta above. No plugins and no config are installed: a plugin manager
# fetches and runs unpinned code at startup. Bumping NVIM_VERSION means
# recomputing both hashes (sha256sum on the release .tar.gz files).
ARG NVIM_VERSION=0.12.6
ARG NVIM_SHA256_ARM64=8f1f64a0bdb97247034038c3823c6cbad5bdf9ecd5751b85494b71c3ee04c815
ARG NVIM_SHA256_AMD64=474430d53e6264f6d6dd18db42d6dc9df3a1b56ca9e88a325bbf860e1a811d87
RUN ARCH=$(dpkg --print-architecture) && \
  case "$ARCH" in \
    arm64) NVIM_ARCH=arm64;  NVIM_SHA256="$NVIM_SHA256_ARM64" ;; \
    amd64) NVIM_ARCH=x86_64; NVIM_SHA256="$NVIM_SHA256_AMD64" ;; \
    *) echo "ERROR: no recorded neovim hash for arch '$ARCH'"; exit 1 ;; \
  esac && \
  curl -fsSLo /tmp/nvim.tar.gz "https://github.com/neovim/neovim/releases/download/v${NVIM_VERSION}/nvim-linux-${NVIM_ARCH}.tar.gz" && \
  echo "$NVIM_SHA256  /tmp/nvim.tar.gz" | sha256sum -c - && \
  tar -C /opt -xzf /tmp/nvim.tar.gz && \
  ln -s "/opt/nvim-linux-${NVIM_ARCH}/bin/nvim" /usr/local/bin/nvim && \
  rm /tmp/nvim.tar.gz && \
  nvim --version | head -1

# Set up non-root user
USER $USERNAME

ENV NPM_CONFIG_PREFIX=/usr/local/share/npm-global
ENV PATH=$PATH:/usr/local/share/npm-global/bin

ENV SHELL=/bin/zsh
ENV EDITOR=nano
ENV VISUAL=nano

# Powerlevel10k theme via zsh-in-docker — downloaded to a file and
# sha256-verified before execution, never piped straight into sh. The recorded
# hash is trust-on-first-use: it guarantees the asset never changes out from
# under us, but the first recording was computed from a download, so confirm it
# against the upstream release once if you haven't. Same recompute rule as
# git-delta when bumping the version.
#
# Oh My Zsh and Powerlevel10k are pinned to commits. Left alone,
# zsh-in-docker runs Oh My Zsh's install.sh from `master` unverified (curl
# into sh) and clones Powerlevel10k's `master`, so every build would run
# whatever those branches held that day. Cloning Oh My Zsh first makes
# zsh-in-docker skip its installer; Powerlevel10k is reset to its pin right
# after the clone, before anything sources it. Oh My Zsh's own updater is
# off (the zstyle line): it would `git pull` master on a prompt every 13
# days. Updates arrive as Renovate PRs that bump the commits below.
ARG ZSH_IN_DOCKER_VERSION=1.2.1
ARG ZSH_IN_DOCKER_SHA256=0cf15b6f9c63a8103eb33bad87dc4b43fed0e0ad5884dff90f943ee1e868796e
ARG OH_MY_ZSH_COMMIT=2dee1cb94f5221de0bc13f4f3fa3680d58207f9e
ARG POWERLEVEL10K_COMMIT=50a35cc8d9f1488d18fb8aea6cddcfc31189cc9f
RUN pin_clone() { \
    git init -q "$2" && \
    git -C "$2" remote add origin "$1" && \
    git -C "$2" fetch -q --depth 1 origin "$3" && \
    git -C "$2" checkout -q --detach FETCH_HEAD && \
    test "$(git -C "$2" rev-parse HEAD)" = "$3"; \
  } && \
  pin_clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh" "$OH_MY_ZSH_COMMIT" && \
  wget -qO /tmp/zsh-in-docker.sh "https://github.com/deluan/zsh-in-docker/releases/download/v${ZSH_IN_DOCKER_VERSION}/zsh-in-docker.sh" && \
  echo "$ZSH_IN_DOCKER_SHA256  /tmp/zsh-in-docker.sh" | sha256sum -c - && \
  sh /tmp/zsh-in-docker.sh \
  -a "zstyle ':omz:update' mode disabled" \
  -p git \
  -p fzf \
  -a "source /usr/share/doc/fzf/examples/key-bindings.zsh" \
  -a "source /usr/share/doc/fzf/examples/completion.zsh" \
  -a "export HISTFILE=/commandhistory/.zsh_history" \
  -a "setopt INC_APPEND_HISTORY SHARE_HISTORY" \
  -x && \
  rm /tmp/zsh-in-docker.sh && \
  p10k="$HOME/.oh-my-zsh/custom/themes/powerlevel10k" && \
  git -C "$p10k" fetch -q --depth 1 origin "$POWERLEVEL10K_COMMIT" && \
  git -C "$p10k" checkout -q --detach FETCH_HEAD && \
  test "$(git -C "$p10k" rev-parse HEAD)" = "$POWERLEVEL10K_COMMIT"

# Appended AFTER zsh-in-docker's own block: its `-a` lines land before
# oh-my-zsh is sourced and before its POWERLEVEL9K_* defaults, which would
# override anything set earlier. Right prompt = a per-command timestamp
# (p10k evaluates it when each prompt is drawn, so it's the time the prompt
# appeared — i.e. when the previous command finished). MODE=compatible plus
# empty separators: the default draws private-use Nerd Font glyphs (U+E0B0
# arrows, folder/branch icons) that render as boxes unless the HOST terminal
# has a Nerd Font — which this image can't arrange — and even "compatible"
# mode's ⮀ (U+2B80) is missing from many fonts. The coloured segment
# backgrounds already delimit the prompt, so drop separators entirely; what
# remains (@branch, ●, ↑) is basic Unicode every font has. Then the shortcuts
# file (COPY'd below; sourced lazily so the order of layers doesn't matter).
RUN printf '%s\n' \
  'POWERLEVEL9K_MODE=compatible' \
  'POWERLEVEL9K_LEFT_SEGMENT_SEPARATOR=""' \
  'POWERLEVEL9K_RIGHT_SEGMENT_SEPARATOR=""' \
  'POWERLEVEL9K_LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL=""' \
  'POWERLEVEL9K_RIGHT_PROMPT_FIRST_SEGMENT_START_SYMBOL=""' \
  'POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(time)' \
  "POWERLEVEL9K_TIME_FORMAT='%D{%H:%M:%S}'" \
  'source /etc/zsh/claude-harness.zsh' >> /home/node/.zshrc

# Updates happen on image rebuild or via `cc-update` (claude-harness.zsh),
# never through Claude Code's own updater. A failed autoupdate leaves a
# half-installed binary, and even a SUCCESSFUL one runs `npm install -g` from
# /workspace where the repo's .npmrc (ignore-scripts=true) applies — stripping
# the native binary the install below exists to link. DISABLE_AUTOUPDATER
# only stops the background check; a manual `claude update` still ran and
# broke the install the same way, so DISABLE_UPDATES blocks that too (it
# makes `claude update` refuse; `cc-update` calls npm directly and is not
# affected). Set BEFORE the install layer: ENV only affects later
# instructions, and the build-time `claude --version` check below is itself
# a claude invocation.
ENV DISABLE_AUTOUPDATER=1 \
    DISABLE_UPDATES=1

# Install Claude Code.
#
#   --include=optional      pulls the platform-native binary
#                           (@anthropic-ai/claude-code-linux-arm64 and friends)
#   --allow-scripts=<pkg>   lets its postinstall link that binary into place.
#                           npm >= 12 (what `npm install -g npm@latest` above
#                           gives us) blocks ALL lifecycle scripts unless the
#                           package is named in allowScripts; without this the
#                           wrapper installs, the binary does not, and the
#                           build fails at `claude --version` below with
#                           "native binary not installed". Older npm ignores
#                           the flag with a warning and runs scripts anyway.
#   --ignore-scripts=false  the pre-12 override, kept because ignore-scripts=true
#                           inherited from NPM_CONFIG_* env or a runtime
#                           /workspace/.npmrc still blocks scripts on npm < 12,
#                           and because this line doubles as the documented
#                           recipe for any RUNTIME reinstall (see CHANGELOG).
#
# At build time /workspace is empty (the bind mount and its .npmrc exist only
# at runtime), so the .npmrc story applies to runtime reinstalls, where
# ignore-scripts=true (deliberate hardening; STACKS.md §Supply-chain
# hardening) DOES apply to -g installs run from /workspace. `claude --version`
# at the end turns a broken install into a BUILD failure instead of a
# mid-session surprise.
#
# `latest` is a per-rebuild snapshot, not a pin — each rebuild takes the newest
# release, frozen until the next rebuild or a `cc-update`. To pin exactly, put
# the version in devcontainer.json's build arg (it OVERRIDES this default —
# changing only this line does nothing). The flags below are the same ones
# cc-update passes; keep the two in step.
ARG CLAUDE_CODE_VERSION=latest
RUN npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      --include=optional \
      --allow-scripts=@anthropic-ai/claude-code \
      --ignore-scripts=false \
 && claude --version

# Shell shortcuts (cc, ccc, ccr, ccw, cc-help) + first-shell history seeding.
# Sourced at the end of ~/.zshrc (RUN above). Flag-free by itself: the flags
# the shortcuts add come from CLAUDE_SHORTCUT_FLAGS in devcontainer.json's
# containerEnv, so they exist only inside this sandbox and per project.
COPY claude-harness.zsh /etc/zsh/claude-harness.zsh

# Firewall: the script (harness logic) and its domain allowlist (per-project
# data) are baked into the image, so the running container can't widen its
# own egress — changes to either need a rebuild. Both root-owned, 0644/0755.
COPY init-firewall.sh /usr/local/bin/
COPY allowed-domains.txt /etc/init-firewall/allowed-domains.txt
USER root
RUN chmod +x /usr/local/bin/init-firewall.sh && \
  chmod 0644 /etc/init-firewall/allowed-domains.txt && \
  echo "$USERNAME ALL=(root) NOPASSWD: /usr/local/bin/init-firewall.sh" > /etc/sudoers.d/node-firewall && \
  chmod 0440 /etc/sudoers.d/node-firewall

# tmux config for the no-VS-Code path (scripts/agent-sandbox.zsh attaches to a tmux
# session inside the container, so a closed terminal tab doesn't end the
# Claude session). System-wide and root-owned so the agent can't edit the
# file. set-clipboard off: tmux would otherwise forward OSC 52 sequences,
# letting a command in the container write the HOST clipboard.
# allow-passthrough off: no relaying of raw escape sequences from a pane to
# the host terminal (terminal emulators have had code-execution bugs in
# exactly that path). Neither is a hard boundary — any pane can run
# `tmux set` — they close the default channel, not the capability.
RUN printf '%s\n' \
  'set -g default-shell /bin/zsh' \
  'set -g history-limit 50000' \
  'set -g set-clipboard off' \
  'set -g allow-passthrough off' \
  'set -g mouse on' > /etc/tmux.conf && \
  chmod 0644 /etc/tmux.conf

# Neovim defaults: netrw (the built-in file browser) as an IDE-style tree on
# the left — open it with :Lexplore. A plugin/ file under /etc/xdg is the
# one system location nvim loads even when ~/.config/nvim/init.lua exists
# (sysinit.lua is never read; /etc/xdg/nvim/init.lua is skipped once a user
# config exists). plugin/ runs AFTER the user's init.lua, so each value is
# set only if still unset — the user config stays the override.
# Root-owned, so the agent can't change it.
RUN mkdir -p /etc/xdg/nvim/plugin && \
  printf '%s\n' \
  'local defaults = {' \
  '  netrw_liststyle = 3,     -- tree view' \
  '  netrw_browse_split = 4,  -- open files in the previous window' \
  '  netrw_winsize = 25,      -- :Lexplore width in percent' \
  '  netrw_banner = 0,        -- hide the help banner' \
  '}' \
  'for k, v in pairs(defaults) do' \
  '  if vim.g[k] == nil then vim.g[k] = v end' \
  'end' > /etc/xdg/nvim/plugin/harness-defaults.lua && \
  chmod 0644 /etc/xdg/nvim/plugin/harness-defaults.lua

# Mark /workspace as a safe git directory. On Docker Desktop's virtiofs a
# bind-mounted file can briefly report a different owner, and git then
# refuses with "detected dubious ownership". VS Code's Dev Containers
# extension adds this exception itself; agent-sandbox (no VS Code) does
# not, so the image carries it. System-level config in /etc/gitconfig is
# root-owned, so the agent can't widen it.
RUN git config --system --add safe.directory /workspace
USER $USERNAME

# Everything ABOVE the marker line below is harness: scripts/sync-harness.sh
# replaces it wholesale with the boilerplate's current Dockerfile and KEEPS
# everything below the marker. So put stack toolchains and other
# project-specific layers BELOW it (recipes: STACKS.md), never above. Layers
# there run as `node`; wrap steps that need root in `USER root` …
# `USER $USERNAME`. Prefer a devcontainer.json feature for a toolchain where
# one exists — then no Dockerfile edit is needed at all.
# ==== PROJECT LAYERS ==== (keep this line verbatim, column 1, nothing appended)
