#!/bin/bash
# .deb を並べて、署名付きの apt リポジトリを作る。
# gpg の鍵束に、署名用の秘密鍵が 1 つだけ入っている状態で実行すること。
#
#   scripts/build-repo.sh DEB_DIR OUT_DIR
set -euo pipefail

DEB_DIR=$(realpath "$1")
mkdir -p "$2"
OUT_DIR=$(realpath "$2")
ROOT=$(realpath "$(dirname "$0")/..")

mapfile -t KEYS < <(gpg --batch --with-colons --list-secret-keys | awk -F: '/^sec/{want=1} /^fpr/&&want{print $10; want=0}')
if [ "${#KEYS[@]}" -ne 1 ]; then
  echo "ERROR: 秘密鍵は 1 つだけにしてください (今は ${#KEYS[@]} 個)" >&2
  exit 1
fi

cp "$ROOT"/site/* "$OUT_DIR/"
gpg --batch --armor --export "${KEYS[0]}" > "$OUT_DIR/akaza.asc"

cd "$OUT_DIR"
mkdir -p pool/main/a/akaza dists/stable/main/binary-amd64
cp "$DEB_DIR"/*.deb pool/main/a/akaza/

# Architecture: all のパッケージも binary-amd64 の目録に含める
apt-ftparchive packages pool > dists/stable/main/binary-amd64/Packages
gzip -9kn dists/stable/main/binary-amd64/Packages
xz -9k dists/stable/main/binary-amd64/Packages

apt-ftparchive \
  -o APT::FTPArchive::Release::Origin=Akaza \
  -o APT::FTPArchive::Release::Label=Akaza \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures=amd64 \
  -o APT::FTPArchive::Release::Components=main \
  release dists/stable > Release.tmp
mv Release.tmp dists/stable/Release

gpg --batch --yes --local-user "${KEYS[0]}" --clearsign -o dists/stable/InRelease dists/stable/Release
gpg --batch --yes --local-user "${KEYS[0]}" --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release

grep -E '^(Package|Version|Filename):' dists/stable/main/binary-amd64/Packages
