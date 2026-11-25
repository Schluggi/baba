#!/bin/sh
set -eu

VERSION="${1:?version required}"
DATE="${2:-$(date -u +%Y-%m-%d)}"
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"

cd "$ROOT"

sed -i "s/^__version__ = .*/__version__ = '${VERSION}'/" src/baba.py
sed -i "s/^__versionDate__ = .*/__versionDate__ = '${DATE}'/" src/baba.py

# Embed current Gitea Debian signing key so apt trusts the registry after install.
packaging/fetch-debian-key.sh "$ROOT/packaging/repo/schluggi-archive-keyring.asc"

mkdir -p dist
rm -f dist/*.deb dist/*.rpm

export VERSION
nfpm package --config packaging/nfpm.yaml --packager deb --target "dist/baba-v${VERSION}.deb"
nfpm package --config packaging/nfpm.yaml --packager rpm --target "dist/baba-v${VERSION}.rpm"
