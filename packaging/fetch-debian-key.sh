#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/packaging/repo/schluggi-archive-keyring.asc}"

GITEA_URL="${GITEA_URL:-https://git.gecloud.pl}"
GITEA_URL="${GITEA_URL%/}"
PACKAGE_OWNER="${PACKAGE_OWNER:-schluggi}"

mkdir -p "$(dirname "$OUT")"
# Accessing repository.key creates the owner keypair if missing.
if [ -n "${REGISTRY_TOKEN:-}" ]; then
  curl --fail --silent --show-error \
    --user "${REGISTRY_USER:?REGISTRY_USER required when REGISTRY_TOKEN is set}:${REGISTRY_TOKEN}" \
    "${GITEA_URL}/api/packages/${PACKAGE_OWNER}/debian/repository.key" \
    -o "$OUT"
else
  curl --fail --silent --show-error \
    "${GITEA_URL}/api/packages/${PACKAGE_OWNER}/debian/repository.key" \
    -o "$OUT"
fi

test -s "$OUT" || { echo "empty debian repository key" >&2; exit 1; }
echo "Wrote Debian repository key to $OUT"
