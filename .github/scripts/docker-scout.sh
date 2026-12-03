#!/usr/bin/env bash
set -euo pipefail

version=1.30.0
sha256=bd8d24896d2aa0f9e01d25830ac53cfd416a3254f8fbfce2cb10bcd7a1afe152
scout_dir="$(mktemp -d)"
trap 'rm -rf -- "$scout_dir"' EXIT
archive="$scout_dir/docker-scout.tar.gz"

# The Scout action downloads through the unauthenticated GitHub API and can hit a shared rate limit.
curl --fail --silent --show-error --location --retry 3 --proto '=https' --max-time 120 \
  "https://github.com/docker/scout-cli/releases/download/v${version}/docker-scout_${version}_linux_amd64.tar.gz" \
  --output "$archive"
printf '%s  %s\n' "$sha256" "$archive" | sha256sum --check --strict
tar -xzf "$archive" -C "$scout_dir" docker-scout
"$scout_dir/docker-scout" "$@"
