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
