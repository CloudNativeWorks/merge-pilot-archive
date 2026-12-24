#!/usr/bin/env bash
# Downloads Merge Pilot for Docker, checks it and unpacks it into ./merge-pilot:
#   curl -fsSL https://archive.merge-pilot.com/get.sh | bash                  the newest version
#   curl -fsSL https://archive.merge-pilot.com/get.sh | bash -s -- <version>  a given one
# It installs nothing by itself. Over an existing folder it is the first half of
# an upgrade: your .env, extra.env, tls/, ca-certs/ and backups/ stay.
set -euo pipefail

main() {
  local base="${MERGE_PILOT_ARCHIVE:-https://archive.merge-pilot.com}" v="${1:-}" name sum tmp
  command -v curl >/dev/null || { echo "error: curl is not installed" >&2; exit 1; }
  [[ -n "$v" ]] || v="$(curl -fsSL "$base/docker/latest" | tr -d '[:space:]')"
  [[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "error: not a version: $v" >&2; exit 1; }
  name="merge-pilot-docker-$v.tar.gz"
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064 # expanded now: tmp is gone when the trap runs
  trap "rm -rf '$tmp'" EXIT
  curl -fsSL -o "$tmp/$name" "$base/docker/$name" || { echo "error: version $v cannot be downloaded from $base" >&2; exit 1; }
  curl -fsSL -o "$tmp/$name.sha256" "$base/docker/$name.sha256"
  if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi
  (cd "$tmp" && "${sum[@]}" -c "$name.sha256" >/dev/null) || { echo "error: $name does not match its SHA-256" >&2; exit 1; }
  tar -xzf "$tmp/$name" --no-same-owner
  echo "Merge Pilot $v is in $(pwd)/merge-pilot"
  if [[ -f merge-pilot/.env ]]; then echo "Upgrade: cd merge-pilot && ./install.sh"
  else echo "Install: cd merge-pilot && ./install.sh --host <the name or IP address it is reached at>"; fi
}

main "$@"
