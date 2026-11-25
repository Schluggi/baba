#!/bin/sh
set -eu

VERSION="${1:?version required}"
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"

GITEA_URL="${GITEA_URL:?GITEA_URL required}"
REGISTRY_USER="${REGISTRY_USER:?REGISTRY_USER required}"
REGISTRY_TOKEN="${REGISTRY_TOKEN:?REGISTRY_TOKEN required}"
PACKAGE_OWNER="${PACKAGE_OWNER:-schluggi}"
DEBIAN_DISTRIBUTION="${DEBIAN_DISTRIBUTION:-stable}"
DEBIAN_COMPONENT="${DEBIAN_COMPONENT:-main}"

# Strip trailing slash from Gitea URL
GITEA_URL="${GITEA_URL%/}"

DEB="$ROOT/dist/baba-v${VERSION}.deb"
RPM="$ROOT/dist/baba-v${VERSION}.rpm"

test -f "$DEB" || { echo "missing $DEB" >&2; exit 1; }
test -f "$RPM" || { echo "missing $RPM" >&2; exit 1; }

echo "Publishing Debian package to ${PACKAGE_OWNER}/${DEBIAN_DISTRIBUTION}/${DEBIAN_COMPONENT}"
curl --fail --silent --show-error \
  --user "${REGISTRY_USER}:${REGISTRY_TOKEN}" \
  --upload-file "$DEB" \
  "${GITEA_URL}/api/packages/${PACKAGE_OWNER}/debian/pool/${DEBIAN_DISTRIBUTION}/${DEBIAN_COMPONENT}/upload"

echo "Publishing RPM package to ${PACKAGE_OWNER}"
# ?sign=true signs the RPM with the registry key so gpgcheck=1 works on clients.
curl --fail --silent --show-error \
  --user "${REGISTRY_USER}:${REGISTRY_TOKEN}" \
  --upload-file "$RPM" \
  "${GITEA_URL}/api/packages/${PACKAGE_OWNER}/rpm/upload?sign=true"

echo "Published baba v${VERSION} to Gitea package registries"
