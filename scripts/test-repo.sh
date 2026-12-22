#!/bin/bash
# 作った apt リポジトリを手元の HTTP で配り、実際に apt でインストールできるかを確かめる。
# システムにインストールするので、使い捨ての環境で root で実行すること。
#
#   scripts/test-repo.sh SITE_DIR
set -euo pipefail

SITE_DIR=$(realpath "$1")
URL=http://127.0.0.1:8765
export DEBIAN_FRONTEND=noninteractive

python3 -I -m http.server 8765 --bind 127.0.0.1 --directory "$SITE_DIR" >/dev/null 2>&1 &
SERVER=$!
trap 'kill $SERVER' EXIT
sleep 1

# 利用者向けの手順と同じ形で登録する。配布元の URL だけを手元のものに変える
install -d -m 0755 /etc/apt/keyrings
install -m 0644 "$SITE_DIR/akaza.asc" /etc/apt/keyrings/akaza.asc
sed "s#^URIs:.*#URIs: $URL/#" "$SITE_DIR/akaza.sources" > /etc/apt/sources.list.d/akaza.sources

apt-get update
apt-get install -y ibus-akaza

# 目録の中で一番新しい版が入ったか
want=$(awk '/^Package: ibus-akaza$/{p=1} p&&/^Version:/{print $2; p=0}' \
  "$SITE_DIR/dists/stable/main/binary-amd64/Packages" | sort -V | tail -1)
got=$(dpkg-query -W -f '${Version}' ibus-akaza)
echo "installed: $got (expected: $want)"
[ "$got" = "$want" ]
