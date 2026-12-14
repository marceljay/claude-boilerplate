# Security templates

Opt-in files that `/init` copies into a project on request. Harness syncs
update this directory, never the copies.

| File | Copied to | What it does |
|---|---|---|
| `security-scan.yml` | `.github/workflows/` | Weekly Trivy scan of the lockfiles and the dev container image. A fixable HIGH/CRITICAL finding fails the run; GitHub emails the owner. Needs no account or token. |
| `renovate.json` | repository root | Update PRs for lockfiles, GitHub Actions, and annotated `*_VERSION` pins. Needs the Renovate GitHub App installed on the repo. |

**Pinning a tool version in your Dockerfile layers or a workflow:** put
`# renovate: datasource=<datasource> depName=<name>` on the line directly
above the `ARG X_VERSION=…` or `X_VERSION: …` line, e.g.

```dockerfile
# renovate: datasource=github-releases depName=astral-sh/uv
ARG UV_VERSION=0.9.2
```

If a sha256 pin goes with the version, update it in the same PR. The build
fails until you do.

The harness part of `.devcontainer/Dockerfile` (above the PROJECT LAYERS
marker) is excluded. It is tracked in the boilerplate's own repository and
reaches projects through `sync-harness.sh`.

**Accepting a finding:** add its ID to `.trivyignore` at the repository root,
one per line with a `# reason` comment, and remove it once a fix ships
(`CVE-… exp:YYYY-MM-DD` makes an entry expire on its own). The workflow
already ignores two image findings that apply to every project on the
harness Dockerfile: kernel headers (`linux-libc-dev`; a container runs the
host's kernel) and npm's bundled tar 7.x until 2027-02-15; see its
"Write the image-scan ignore policy" step.
