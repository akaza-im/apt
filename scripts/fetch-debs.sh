#!/bin/bash
# akaza のリリースから、新しい順に KEEP 版ぶんの .deb をダウンロードする。
#
#   scripts/fetch-debs.sh DEB_DIR
set -euo pipefail

DEB_DIR=$1
SOURCE_REPO=${SOURCE_REPO:-akaza-im/akaza}
# GitHub Pages はサイト全体で 1GB まで。1 版が約 113MB なので 3 版だけ置く。
KEEP=${KEEP:-3}

mkdir -p "$DEB_DIR"

gh api "repos/$SOURCE_REPO/releases?per_page=50" | jq -r --argjson keep "$KEEP" '
  [ .[]
    | select((.draft or .prerelease) | not)
    | select(any(.assets[]; .name | endswith(".deb")))
  ]
  | sort_by(.published_at) | reverse | .[:$keep][]
  | .assets[] | select(.name | endswith(".deb"))
  | [.id, .name, .digest] | @tsv
' > "$DEB_DIR/assets.tsv"

if [ ! -s "$DEB_DIR/assets.tsv" ]; then
  echo "ERROR: $SOURCE_REPO に .deb 付きのリリースがありません" >&2
  exit 1
fi

while IFS=$'\t' read -r id name digest; do
  echo "$name"
  gh api -H 'Accept: application/octet-stream' "repos/$SOURCE_REPO/releases/assets/$id" > "$DEB_DIR/$name"
  echo "${digest#sha256:}  $DEB_DIR/$name" | sha256sum -c --quiet -
done < "$DEB_DIR/assets.tsv"
rm "$DEB_DIR/assets.tsv"
