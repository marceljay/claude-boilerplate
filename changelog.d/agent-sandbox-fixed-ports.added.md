- **Fixed host ports for `agent-sandbox`.** A `<host>:<container>` line in
  `.devcontainer/agent-sandbox-ports` always publishes on that host port
  (loopback only); a bare port still gets one Docker picks. Before a
  container is created or started, its fixed ports are checked against
  running containers and other programs on the machine; a taken port stops
  the start and names the holder. Fixed pairs reach the container as
  `AGENT_SANDBOX_PORTS`, so `/dev` prints the real URL.
  `agent-sandbox-ports --suggest` picks a random free block of ten ports in
  20000-29999 and offers to write one; `sync-harness.sh` asks the same when
  a project lists no ports. agent-sandbox.zsh 1.8.0: reinstall with
  `scripts/sync-harness.sh --install-shell`.
