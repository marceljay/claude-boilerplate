- A malformed line in `.devcontainer/allowed-domains.txt` now stops
  `agent-sandbox`, `agent-sandbox-rebuild` and VS Code's "Reopen in
  Container" before the image build, naming the line. Before, the build
  ran to the end and the firewall rejected the file at the first
  container start. agent-sandbox.zsh 1.7.2.
