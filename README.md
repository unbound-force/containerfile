# containerfile

Container image for running [OpenCode](https://opencode.ai) and the full
[Unbound Force](https://github.com/unbound-force) toolchain inside Podman
containers. Security through isolation.

## Prerequisites

- **Podman** installed and configured for rootless operation
- **A project directory** with a git repository to mount into the container

Optional:

- **Ollama** running on the host at `localhost:11434` (enables Dewey
  semantic embeddings). The container connects via
  `DEWEY_EMBEDDING_ENDPOINT=http://host.containers.internal:11434`.
  Ollama is never installed inside the container.

## Quick Start

The image ships a **pinned** opencode version. Two variants exist:
`Containerfile` (opencode **1.19.6**, tag `:v1`, also `:latest` until cutover)
and `Containerfile.v2` (opencode **2.6.6**, tag `:v2`). The pin is an `ARG`
(`OPENCODE_VERSION`) — bump it only as a deliberate, review-gated change.

```bash
# Build the v1 variant (opencode 1.19.6)
podman build -t opencode-dev -f Containerfile .

# Build the v2 variant (opencode 2.6.6)
podman build -t opencode-dev:v2 -f Containerfile.v2 .

# Run interactively with your project mounted
podman run -it --rm \
  --memory 8g --cpus 4 \
  -v ./my-project:/workspace:Z \
  -e DEWEY_EMBEDDING_ENDPOINT=http://host.containers.internal:11434 \
  opencode-dev
```

## Deployment Models

### Model A: Interactive Development

Read-write volume mount with shell access. The agent has direct access
to your project files. Use when you trust the agent and want immediate
file changes.

```bash
podman run -it --rm \
  --memory 8g --cpus 4 \
  -v ./my-project:/workspace:Z \
  -e DEWEY_EMBEDDING_ENDPOINT=http://host.containers.internal:11434 \
  opencode-dev
```

**Security properties**: Agent can read and write host files directly.
Resource limits enforced. No secrets in image.

### Model B: Headless Server

Maximum isolation. The source directory is mounted read-only. The agent
works on an internal writable copy. Changes are extracted via
`git format-patch` for human review before applying to the host.

```bash
# Start the headless server
podman-compose up -d

# Connect from the host
./scripts/connect.sh

# After the agent makes changes, extract them
podman exec opencode-server /usr/local/bin/extract-changes.sh

# Review and apply patches on the host
git am < patches/*.patch

# Stop the server
podman-compose down
```

The `podman-compose.yml` mounts the host project directory as read-only
at `/workspace` and provides a separate writable volume where the agent
operates. The entrypoint creates a working copy from the read-only
source. The host source is never modified directly.

**Security properties**: Agent cannot modify host files. Read-only source
mount. Changes require human review via format-patch. Resource limits
enforced. No secrets in image.

### Model C: CDE / Eclipse Che

Cloud development environment for Eclipse Che or Red Hat Dev Spaces.

**Option 1 — Custom image (fast startup)**: Use `devfile.yaml`, which
references the pre-built `quay.io/unbound-force/opencode-dev:latest`
image. All tools are immediately available.

**Option 2 — Dynamic (no custom image)**: Use `devfile-dynamic.yaml`,
which uses the Universal Developer Image and installs tools via
`postStart` commands. Slower startup, but no custom image dependency.

**Security properties**: Workspace-level isolation managed by Eclipse
Che. Resource limits set in devfile. No secrets in image.

### CDE Endpoints

Both devfiles expose public endpoints for agent-built applications so
engineers can demo web apps and APIs directly from the Che workspace:

| Endpoint | Port | Exposure | Use Case |
|----------|------|----------|----------|
| `opencode-server` | 4096 | internal | OpenCode server (accessed via `opencode attach`) |
| `demo-http` | 3000 | public | Agent-built web apps (Next.js, Vite, etc.) |
| `demo-api` | 8080 | public | Agent-built API servers (Go, Spring, etc.) |
| `demo-alt` | 8443 | public | Alternate services or HTTPS endpoints |

Che manages ingress and authentication for public endpoints — each gets
a unique URL accessible from outside the workspace. If the agent builds
on a port not listed here, add a temporary endpoint via the Che UI.

### Ollama in CDE

The `DEWEY_EMBEDDING_ENDPOINT` environment variable controls Dewey's
connection to Ollama for semantic embeddings. The default is empty in
the devfiles, which means Dewey uses keyword-only search (fully
functional, no embeddings).

Configure per environment:

| Environment | Value | How to Set |
|-------------|-------|------------|
| **Local Podman** | `http://host.containers.internal:11434` | Set in `podman-compose.yml` or `-e` flag (already configured) |
| **CDE / Kubernetes** | Ollama service URL (e.g., `http://ollama.my-namespace:11434`) | Che user preferences or K8s ConfigMap/Secret |
| **No Ollama** | `""` (empty) | Default in devfiles — keyword search works, semantic search disabled |

Ollama is never installed inside the container (Constitution I). When
the endpoint is empty or unreachable, the container starts normally and
Dewey falls back to keyword search.

### Factory URLs

Eclipse Che supports one-click workspace creation via factory URLs.
Navigate to the URL and Che creates a workspace automatically.

By default, Che uses `devfile.yaml` at the repository root:

```
https://<che-host>/#https://github.com/unbound-force/containerfile
```

To use the dynamic devfile (UDI + postStart), append the devfile path:

```
https://<che-host>/#https://github.com/unbound-force/containerfile?devfilePath=devfile-dynamic.yaml
```

Replace `<che-host>` with your Eclipse Che instance hostname
(e.g., `che.example.com`).

### Red Hat Dev Spaces

Expected to be compatible with Red Hat OpenShift Dev Spaces. Not yet
tested in a Dev Spaces environment.

Known differences from open-source Eclipse Che:

- **Per-user namespaces** — Dev Spaces creates a Kubernetes namespace
  per user automatically
- **OpenShift OAuth** — SSO via OpenShift identity provider instead of
  standalone Keycloak
- **Image registry** — container images must come from a trusted
  registry (quay.io is fine)

For more information, see the
[Red Hat Dev Spaces documentation](https://developers.redhat.com/products/openshift-dev-spaces/overview).

## Security Model

These constraints are non-negotiable:

1. **Podman rootless** — no daemon, user namespace isolation
2. **Non-root user** — container runs as `dev` (or `user` for UDI variant)
3. **No secrets in image** — no SSH keys or git push tokens
4. **Read-only mounts** — headless mode (Model B) mounts source read-only
5. **Resource limits** — `--memory 8g --cpus 4`
6. **SELinux** — volume mounts use `:Z` relabeling on Fedora
7. **Ollama on host** — never installed in the container; connects via
   `DEWEY_EMBEDDING_ENDPOINT`

## Change Extraction

In headless mode (Model B), the agent cannot write to the host
filesystem. Changes are extracted using `git format-patch`:

```bash
# Extract patches to stdout
podman exec opencode-server /usr/local/bin/extract-changes.sh

# Extract patches to a directory
podman exec opencode-server /usr/local/bin/extract-changes.sh /tmp/patches

# Apply patches on the host after review
git am < patches/*.patch
```

The extract script detects uncommitted changes, creates a temporary
commit if needed, and generates standard `git format-patch` output.
In interactive mode (Model A), the agent writes directly to the
mounted project directory — no extraction needed.

## Smoke Test Suite

After building any image variant, run the full smoke test:

```bash
IMAGE=opencode-dev scripts/smoke-test.sh Containerfile
IMAGE=opencode-dev:v2 scripts/smoke-test.sh Containerfile.v2
IMAGE=opencode-dev-udi EXPECT_USER=user scripts/smoke-test.sh Containerfile.udi
```

It checks that `opencode --version` is exactly the version the Containerfile
pins, that the other tools run, and that the container isn't root. CI runs the
same script before it pushes an image.

Build the UDI variant:

```bash
podman build -t opencode-dev-udi -f Containerfile.udi .
```

## OpenCode v1 / v2 Variants

| Tag | opencode | Built from | Notes |
|-----|----------|------------|-------|
| `:v1`, `:latest`, `:v1-1.19.6` | 1.19.6 | `Containerfile` | Default; `:latest` moves to v2 only at cutover (unbound-force/unbound-force#807) |
| `:v2`, `:v2-2.6.6` | 2.6.6 | `Containerfile.v2` | For verification and the v2 migration (unbound-force/unbound-force#797) |

Both variants are multi-arch (linux/arm64+amd64) and carry
`LABEL io.unbound-force.opencode-version` so tooling can read the pin.
The two Containerfiles differ only in `ARG OPENCODE_VERSION` (enforced by
`scripts/check-opencode-version-pin.sh` in CI).

### Running the v2 image against a checkout

Mount a **separate clone**, not your main checkout. v2 may write into
`.opencode/` or next to `opencode.json`, and that can break a v1 checkout
(see unbound-force/unbound-force#798). A `git worktree` keeps the files apart
too, but its `.git` points to a host path that isn't in the container, so git
fails there.

```bash
git clone ./my-project ./my-project.v2
podman run -it --rm \
  --memory 8g --cpus 4 \
  -v ./my-project.v2:/workspace:Z \
  quay.io/unbound-force/opencode-dev:v2 bash

# In the container
opencode --version   # opencode v2.6.6
```

### Changing a pin

Edit `ARG OPENCODE_VERSION` in the Containerfile, then run
`scripts/check-opencode-version-pin.sh`. It stops at the first place that
still has the old version.

## Repository Structure

```
Containerfile              Multi-arch OCI image (Fedora base) — opencode 1.19.6
Containerfile.v2           Multi-arch OCI image — opencode 2.6.6
Containerfile.udi          CDE variant (UDI base)
devfile.yaml               Eclipse Che workspace (custom image)
devfile-dynamic.yaml       Eclipse Che workspace (UDI + postStart)
podman-compose.yml         Headless server orchestration
scripts/
  install-uf-tools.sh      Install all UF tools via go install + npm
  check-opencode-version-pin.sh  Check that every OpenCode pin agrees
  smoke-test.sh            Test a built image against its Containerfile
  entrypoint.sh            Container entrypoint
  extract-changes.sh       Git format-patch extraction
  connect.sh               Host-side attach script
.github/workflows/
  build-push.yml           CI: multi-arch build + push to quay.io (v1, latest)
  build-push-v2.yml        CI: the same for the v2 image
```

## Troubleshooting

| Problem | Cause | Solution |
|---------|-------|----------|
| `host.containers.internal` not resolving | Podman version or platform limitation | Set `DEWEY_EMBEDDING_ENDPOINT` to host IP manually |
| SELinux denying volume access | Missing `:Z` relabel | Add `:Z` suffix to volume mount |
| `go install` fails during build | Network access required | Ensure build environment has internet access |
| OpenCode not starting | Port 4096 already in use | Stop conflicting process or change port mapping |
| `whoami` returns `root` | Containerfile `USER` instruction missing | Verify `USER dev` is the final user instruction |

## License

Apache 2.0 — see [LICENSE](LICENSE).
