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
