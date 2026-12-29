#!/usr/bin/env bash
# check-opencode-version-pin.sh — keep every OpenCode pin consistent.
#
# The Containerfiles hold the pins. This checks that:
#   - Containerfile pins a 1.x version and Containerfile.v2 a 2.x version
#   - those two files differ only in ARG OPENCODE_VERSION
#   - Containerfile.udi and devfile-dynamic.yaml use the v1 pin
#   - the published version tags match the pins
#
# CI runs it in the smoke step of both image workflows, before anything
# is pushed.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "check-opencode-version-pin: $*" >&2; exit 1; }
pin() { sed -n 's/^ARG OPENCODE_VERSION=//p' "$1"; }

v1=$(pin Containerfile)
v2=$(pin Containerfile.v2)
udi=$(pin Containerfile.udi)

[[ $v1 =~ ^1\.[0-9]+\.[0-9]+$ ]] || fail "Containerfile pins '$v1', want 1.x.y"
[[ $v2 =~ ^2\.[0-9]+\.[0-9]+$ ]] || fail "Containerfile.v2 pins '$v2', want 2.x.y"
[ "$udi" = "$v1" ] || fail "Containerfile.udi pins '$udi', Containerfile pins '$v1'"

diff <(grep -v '^ARG OPENCODE_VERSION=' Containerfile) \
     <(grep -v '^ARG OPENCODE_VERSION=' Containerfile.v2) >&2 \
  || fail "Containerfile and Containerfile.v2 differ beyond the pin"

grep -qF "https://opencode.ai/install | bash -s -- --version $v1;" devfile-dynamic.yaml \
  || fail "devfile-dynamic.yaml doesn't install opencode $v1"
grep -qF "latest v1 v1-$v1' }}" .github/workflows/build-push.yml \
  || fail "build-push.yml doesn't publish the tag v1-$v1"
grep -qxF "      tags: v2 v2-$v2" .github/workflows/build-push-v2.yml \
  || fail "build-push-v2.yml doesn't publish the tag v2-$v2"

echo "check-opencode-version-pin: OK (v1=$v1, v2=$v2)"
