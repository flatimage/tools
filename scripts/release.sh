#!/usr/bin/env bash
######################################################################
# release.sh — Build and package a tool binary
#
# Usage: ./scripts/release.sh <tool> <arch>
#   e.g.: ./scripts/release.sh bash x86_64
#         ./scripts/release.sh dwarfs aarch64
#
# Arch names use uname -m convention: x86_64, aarch64, armv7l, i686, riscv64
######################################################################
set -euo pipefail

TOOL="${1:?Usage: $0 <tool> <arch>}"
ARCH="${2:?Usage: $0 <tool> <arch>}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${ROOT_DIR}"

# ── Arch mapping ──────────────────────────────────────────────────

# Map uname -m arch to Docker platform string
declare -A DOCKER_PLATFORM=(
  [x86_64]="linux/amd64"
  [aarch64]="linux/arm64"
  [armv7l]="linux/arm/v7"
  [i686]="linux/386"
  [riscv64]="linux/riscv64"
)

[[ -v "DOCKER_PLATFORM[${ARCH}]" ]] || { echo "Unknown arch: ${ARCH}" >&2; exit 1; }

# ── Per-tool configuration ──────────────────────────────────────────

# Remote versions
declare -A VERSION_REMOTE=(
  [bash]="5.3"
  [dwarfs]="v0.15.1-2"
  [flatcapsule]="v0.1.0"
  [flatroot]="v0.1.0"
)

# External URL overrides (env var → default)
# FLATROOT_URL_RELEASE / FLATCAPSULE_URL_RELEASE are base URLs (download directory);
# the arch-specific filename is appended.
FLATROOT_URL_BASE="${FLATROOT_URL_RELEASE:-https://github.com/flatroot/flatroot/releases/download/${VERSION_REMOTE[flatroot]}}"
FLATROOT_URL="${FLATROOT_URL_BASE}/flatroot-linux-${ARCH}"

FLATCAPSULE_URL_BASE="${FLATCAPSULE_URL_RELEASE:-https://github.com/flatcapsule/flatcapsule/releases/download/${VERSION_REMOTE[flatcapsule]}}"
FLATCAPSULE_URL="${FLATCAPSULE_URL_BASE}/flatcapsule-linux-${ARCH}"

# Binary path inside the container
declare -A CONTAINER_BINARY=(
  [bash]="/dist/bash"
  [busybox]="/build/busybox/busybox"
  [bwrap]="/build/bwrap/build/bwrap"
  [ciopfs]="/build/ciopfs/ciopfs"
  [dwarfs]="/dist/dwarfs_aio"
  [flatcapsule]="/dist/flatcapsule"
  [flatroot]="/dist/flatroot"
  [imagemagick]="/dist/magick"
  [overlayfs]="/build/overlayfs/fuse-overlayfs"
  [unionfs]="/dist/unionfs"
)

# Version extraction regex (applied to: strings <binary> | grep -oP <pattern>)
# Extracts version from the binary's embedded strings without running it.
# Tools not listed here use VERSION_REMOTE instead.
declare -A VERSION_REGEX=(
  [bash]='@\(#\)Bash version \K[^ ]+'
  [busybox]='^%s \K[0-9]+\.[0-9]+\.[0-9]+[^ ]*'
  [bwrap]='bubblewrap \K[0-9]+\.[0-9]+\.[0-9]+'
  [ciopfs]='%s: \K[0-9]+\.[0-9]+'
  [imagemagick]='ImageMagick \K[0-9]+\.[0-9]+\.[0-9]+-[0-9]+'
  [overlayfs]='^[0-9]+\.[0-9]+-?[a-z]*$'
  [unionfs]='unionfs-fuse version: \K[0-9]+\.[0-9]+'
)

# Source URLs
declare -A SOURCE=(
  [bash]="http://ftpmirror.gnu.org/gnu/bash/bash-${VERSION_REMOTE[bash]}.tar.gz"
  [busybox]="https://github.com/mirror/busybox.git"
  [bwrap]="https://github.com/containers/bubblewrap"
  [ciopfs]="https://github.com/martanne/ciopfs"
  [dwarfs]="https://github.com/ruanformigoni/dwarfs"
  [flatcapsule]="https://github.com/flatimage/flatcapsule"
  [flatroot]="https://github.com/flatimage/flatroot"
  [imagemagick]="https://github.com/ImageMagick/ImageMagick"
  [overlayfs]="https://github.com/containers/fuse-overlayfs"
  [unionfs]="https://github.com/rpodgorny/unionfs-fuse"
)

# License flags (space-separated pairs: "type url type url ...")
declare -A LICENSE=(
  [bash]="GPL-3.0 https://www.gnu.org/licenses/gpl.html"
  [busybox]="GPLv2 https://www.busybox.net/license.html"
  [bwrap]="LGPLv2+ https://github.com/containers/bubblewrap/blob/main/LICENSE"
  [ciopfs]="GPLv2 https://github.com/martanne/ciopfs/blob/master/ciopfs.c"
  [dwarfs]="MIT https://github.com/mhx/dwarfs/blob/main/LICENSE GPL-3.0 https://github.com/mhx/dwarfs/blob/main/LICENSE.GPL-3.0"
  [flatcapsule]="Apache-2.0 https://github.com/flatimage/flatcapsule/blob/master/LICENSE"
  [flatroot]="MIT https://github.com/flatimage/flatroot/blob/main/LICENSE"
  [imagemagick]="imagemagick https://imagemagick.org/script/license.php"
  [overlayfs]="GPL-2.0 https://github.com/containers/fuse-overlayfs/blob/main/COPYING"
  [unionfs]="BSD-3-clause https://github.com/rpodgorny/unionfs-fuse/blob/master/LICENSE"
)

# Docker build args (space-separated KEY=VALUE pairs)
declare -A BUILD_ARGS=(
  [bash]="BASH_VERSION=${VERSION_REMOTE[bash]}"
  [dwarfs]="DWARFS_VERSION=${VERSION_REMOTE[dwarfs]} ARCH=${ARCH} DWARFS_SOURCE=${SOURCE[dwarfs]}"
  [flatcapsule]="FLATCAPSULE_URL_RELEASE=${FLATCAPSULE_URL}"
  [flatroot]="FLATROOT_URL_RELEASE=${FLATROOT_URL}"
)

# ── Validation ──────────────────────────────────────────────────────

[[ -v "CONTAINER_BINARY[${TOOL}]" ]] || { echo "Unknown tool: ${TOOL}" >&2; exit 1; }

# ── Build ───────────────────────────────────────────────────────────

DIST_BINARY="./dist/${TOOL}-linux-${ARCH}"

mkdir -p dist

# Build args
BUILD_ARG_FLAGS=""
if [[ -v "BUILD_ARGS[${TOOL}]" ]]; then
  for arg in ${BUILD_ARGS[${TOOL}]}; do
    BUILD_ARG_FLAGS+=" --build-arg ${arg}"
  done
fi

IMAGE_TAG="${TOOL}:${ARCH}"

echo "==> Building ${TOOL} for ${ARCH} (${DOCKER_PLATFORM[${ARCH}]})"
docker build --no-cache --platform "${DOCKER_PLATFORM[${ARCH}]}" \
  ${BUILD_ARG_FLAGS} \
  -f "docker/${TOOL}.dockerfile" \
  -t "${IMAGE_TAG}" .

echo "==> Extracting binary"
CONTAINER_ID=$(docker create --platform "${DOCKER_PLATFORM[${ARCH}]}" "${IMAGE_TAG}")
docker cp "${CONTAINER_ID}:${CONTAINER_BINARY[${TOOL}]}" "${DIST_BINARY}"
docker rm "${CONTAINER_ID}" > /dev/null

# ── Metadata ────────────────────────────────────────────────────────

echo "==> Generating metadata"
SHA="$(sha256sum "${DIST_BINARY}" | awk '{print $1}')"

# Extract version from binary strings (no execution needed, works cross-arch).
# Falls back to VERSION_REMOTE for download-only tools (dwarfs, flatroot).
if [[ -v "VERSION_REGEX[${TOOL}]" ]]; then
  VERSION="$(strings "${DIST_BINARY}" | grep -oP "${VERSION_REGEX[${TOOL}]}" | head -1)"
  [[ -n "${VERSION}" ]] || { echo "ERROR: failed to extract version from ${DIST_BINARY}" >&2; exit 1; }
elif [[ -v "VERSION_REMOTE[${TOOL}]" ]]; then
  VERSION="${VERSION_REMOTE[${TOOL}]}"
else
  echo "ERROR: no version extraction method for ${TOOL}" >&2; exit 1
fi

# Build license flags
LICENSE_FLAGS=""
read -ra license_pairs <<< "${LICENSE[${TOOL}]}"
for ((i=0; i<${#license_pairs[@]}; i+=2)); do
  LICENSE_FLAGS+=" --license ${license_pairs[i]} ${license_pairs[i+1]}"
done

"${SCRIPT_DIR}/metadata.sh" \
  --version "${VERSION}" \
  --source "${SOURCE[${TOOL}]}" \
  --sha "${SHA}" \
  ${LICENSE_FLAGS} \
  > "./dist/${TOOL}-metadata.json"

# ── Validation ──────────────────────────────────────────────────────

METADATA="./dist/${TOOL}-metadata.json"

[[ -f "${DIST_BINARY}" ]] || { echo "ERROR: binary not found: ${DIST_BINARY}" >&2; exit 1; }
[[ -f "${METADATA}" ]]    || { echo "ERROR: metadata not found: ${METADATA}" >&2; exit 1; }
[[ -s "${METADATA}" ]]    || { echo "ERROR: metadata is empty: ${METADATA}" >&2; exit 1; }

echo "==> Done: ${DIST_BINARY}"
