#!/usr/bin/env bash
# smoke-test.sh — check a built image against the Containerfile it came from.
#
# Usage: IMAGE=opencode-dev scripts/smoke-test.sh Containerfile
#        IMAGE=opencode-dev-udi EXPECT_USER=user scripts/smoke-test.sh Containerfile.udi
#
# `opencode --version` must report exactly the version the Containerfile
# pins, so an image can't be published under a version it doesn't hold.
set -euo pipefail

containerfile="${1:?usage: IMAGE=<image> $0 <Containerfile>}"
: "${IMAGE:?set IMAGE to the image to test}"
expect_user="${EXPECT_USER:-dev}"

fail() { echo "smoke-test: ERROR: $*" >&2; exit 1; }

want=$(sed -n 's/^ARG OPENCODE_VERSION=//p' "$containerfile")
[ -n "$want" ] || fail "$containerfile has no ARG OPENCODE_VERSION"

# Skip the entrypoint, which prints its own lines first. v1 prints
# "1.19.6" and v2 prints "opencode v2.6.6".
out=$(podman run --rm --entrypoint opencode "$IMAGE" --version)
got="${out##* }"
got="${got#v}"
echo "opencode --version: $out"
[ "$got" = "$want" ] || fail "$containerfile pins opencode $want, the image has '$out'"

podman run --rm "$IMAGE" uf --version
podman run --rm "$IMAGE" dewey version
podman run --rm "$IMAGE" replicator --version
podman run --rm "$IMAGE" gaze --version
podman run --rm "$IMAGE" go version
podman run --rm "$IMAGE" golangci-lint --version
podman run --rm --entrypoint which "$IMAGE" govulncheck
podman run --rm "$IMAGE" node --version
podman run --rm "$IMAGE" npm --version
podman run --rm "$IMAGE" git --version
podman run --rm "$IMAGE" gh --version

user=$(podman run --rm --entrypoint whoami "$IMAGE")
[ "$user" = "$expect_user" ] || fail "expected user '$expect_user', got '$user'"

echo "smoke-test: OK"
