#!/usr/bin/env bash
#
# Fetch and unpack the pinned upstream source without building it. Useful for
# inspecting the tree or developing a new patch.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/upstream-pin.sh"
CACHE="$ROOT/build/cache"
OUT="$ROOT/build/upstream"

for tool in curl 7z flock sha256sum tar; do
  command -v "$tool" >/dev/null || { echo "missing $tool" >&2; exit 1; }
done

mkdir -p "$CACHE"
TARBALL="$CACHE/NanoVNA-H-${UPSTREAM_VERSION}.tar.gz"
(
  flock 9
  if [[ ! -f "$TARBALL" ]]; then
    tmp="$TARBALL.part.$$"
    curl -L --fail --retry 3 -o "$tmp" "$UPSTREAM_URL"
    # Verify before promoting: a bad download must never become the cache entry.
    if ! echo "${UPSTREAM_SHA256}  ${tmp}" | sha256sum -c - >/dev/null; then
      echo "error: checksum mismatch on downloaded tarball" >&2
      rm -f "$tmp"
      exit 1
    fi
    mv "$tmp" "$TARBALL"
  fi
  echo "${UPSTREAM_SHA256}  ${TARBALL}" | sha256sum -c -
) 9>"$CACHE/NanoVNA-H-${UPSTREAM_VERSION}.lock"

rm -rf "$OUT"
mkdir -p "$OUT"
tar xzf "$TARBALL" -C "$OUT" --strip-components=1
if [[ -f "$OUT/ChibiOS.7z" ]]; then
  7z x -y -o"$OUT" "$OUT/ChibiOS.7z" >/dev/null
  rm -f "$OUT/ChibiOS.7z"
fi

echo "upstream source ready in $OUT"
