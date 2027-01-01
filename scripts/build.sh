#!/usr/bin/env bash
#
# Build one NanoVNA-H firmware flavor from the pinned upstream release.
#
#   scripts/build.sh official     PCLK USB-clock fix on stock firmware
#   scripts/build.sh unofficial   PCLK fix + USBTMC/SCPI USB API
#
# The upstream tarball is downloaded once into build/cache, verified against a
# pinned SHA-256, unpacked into build/work/<flavor>, patched, and built.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VARIANT="${1:-official}"
# Project release identity used in artifact filenames (single-sourced). This is
# independent of UPSTREAM_VERSION, which stays pinned to the tarball we patch.
source "$ROOT/scripts/lib-version.sh"
# Pinned upstream release (single-sourced with fetch-upstream.sh).
source "$ROOT/scripts/upstream-pin.sh"

case "$VARIANT" in
  official)
    PATCHES=(
      patches/0001-usb-clock-pclk.patch
      patches/0021-config-save-flash-status.patch
      patches/0014-flash1-reduce-cal-slots.patch
      patches/0015-official-ui-two-slots.patch
      patches/0023-load-snp-nargs-guard.patch
      patches/0037-config-save-caller-status.patch
    )
    ARTIFACT="$OFFICIAL_ARTIFACT"
    MAKE_ARGS=(TARGET=F072)
    ;;
  unofficial)
    PATCHES=(
      patches/0001-usb-clock-pclk.patch
      patches/0002-usbtmc-scpi.patch
      patches/0003-usbtmc-shell-output.patch
      patches/0004-scpi-foundation-sweep-parity.patch
      patches/0005-m2-binary-data-transfer.patch
      patches/0006-ram0-stack-command.patch
      patches/0007-ram1-ff-fs-tiny.patch
      patches/0008-fix-spi-buffer-alignment.patch
      patches/0009-ram2-stack-sizes.patch
      patches/0010-ram3-measure-memory.patch
      patches/0011-ram4-trace-index.patch
      patches/0012-ram8-headless.patch
      patches/0021-config-save-flash-status.patch
      patches/0013-ram6-flash-backed-cal-data.patch
      patches/0016-flash1-unofficial-three-records.patch
      patches/0017-unofficial-build-o2.patch
      patches/0018-cal-recall-pingpong.patch
      patches/0019-cal-export-checksum.patch
      patches/0020-sd-file-io-bytecount.patch
      patches/0022-caldata-save-invalidate-cache.patch
      patches/0023-load-snp-nargs-guard.patch
      patches/0024-usbtmc-transport-robustness.patch
      patches/0025-sd-tiff-bin-bytecount.patch
      patches/0026-cal-record-write-invalidate.patch
      patches/0027-load-cal-header-rollback.patch
      patches/0028-usbtmc-zero-length-progress.patch
      patches/0029-flash-write-failure-reporting.patch
      patches/0030-release-identity.patch
      patches/0031-usbtmc-bulkout-pad-overflow.patch
      patches/0032-load-cal-checksum-validate.patch
      patches/0033-data-validity-recall-and-clamp.patch
      patches/0034-sd-tiff-rle-bounds.patch
      patches/0035-usbtmc-defer-command-response-pending.patch
      patches/0036-usbtmc-split-message-overflow.patch
      patches/0037-config-save-caller-status.patch
      patches/0038-cal-flash-failure-propagation.patch
      patches/0039-usbtmc-header-staging.patch
      patches/0040-clearconfig-cal-rebuild.patch
      patches/0041-usbtmc-bulkin-pad-ep0-responses.patch
      patches/0042-sd-tiff-rle-nop.patch
    )
    ARTIFACT="$UNOFFICIAL_ARTIFACT"
    MAKE_ARGS=(TARGET=F072 USBTMC=yes)
    ;;
  *)
    echo "usage: $0 {official|unofficial}" >&2
    exit 2
    ;;
esac

CACHE="$ROOT/build/cache"
WORK="$ROOT/build/work/$VARIANT"
DIST="$ROOT/dist/$VARIANT"
TARBALL="$CACHE/NanoVNA-H-${UPSTREAM_VERSION}.tar.gz"

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "error: missing '$1' (see docs/building.md)" >&2
    exit 1
  }
}

need curl
need sha256sum
need tar
need 7z
need patch
need make
need arm-none-eabi-gcc
need flock

mkdir -p "$CACHE" "$DIST"

(
  flock 9
  if [[ ! -f "$TARBALL" ]]; then
    echo "==> downloading upstream ${UPSTREAM_TAG} (${UPSTREAM_COMMIT:0:12})"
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

  echo "==> verifying upstream tarball"
  echo "${UPSTREAM_SHA256}  ${TARBALL}" | sha256sum -c -
) 9>"$CACHE/NanoVNA-H-${UPSTREAM_VERSION}.lock"

echo "==> preparing work tree: $WORK"
rm -rf "$WORK"
mkdir -p "$WORK"
tar xzf "$TARBALL" -C "$WORK" --strip-components=1

# The upstream tarball ships ChibiOS as a 7z archive next to an empty directory.
if [[ -f "$WORK/ChibiOS.7z" ]]; then
  7z x -y -o"$WORK" "$WORK/ChibiOS.7z" >/dev/null
  rm -f "$WORK/ChibiOS.7z"
fi

for patch_file in "${PATCHES[@]}"; do
  echo "==> applying $patch_file"
  patch -d "$WORK" -p1 --forward < "$ROOT/$patch_file"
done

echo "==> building $VARIANT"
make -C "$WORK" clean "${MAKE_ARGS[@]}" >/dev/null
make -C "$WORK" "${MAKE_ARGS[@]}" -j"$(nproc)"

for ext in bin hex elf; do
  cp "$WORK/build/H.$ext" "$DIST/$ARTIFACT.$ext"
done

# Keep the map file for release debugging without cluttering the root.
cp "$WORK/build/H.map" "$DIST/$ARTIFACT.map"

(
  cd "$DIST"
  sha256sum "$ARTIFACT".bin "$ARTIFACT".hex "$ARTIFACT".elf > SHA256SUMS
)

echo
echo "==> $VARIANT firmware written to $DIST"
arm-none-eabi-size "$DIST/$ARTIFACT.elf"
cat "$DIST/SHA256SUMS"
