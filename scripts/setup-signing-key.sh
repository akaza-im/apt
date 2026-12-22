#!/bin/bash
# 署名用の鍵を作り、秘密鍵を GitHub Actions の secret に登録する。最初に一度だけ、手元で実行する。
# 秘密鍵は画面に表示しない。バックアップを 1 つだけファイルに書き出す。
#
#   scripts/setup-signing-key.sh [REPO]
set -euo pipefail

REPO=${1:-akaza-im/apt}
BACKUP=${BACKUP:-$HOME/akaza-apt-signing-key.asc}

if [ -e "$BACKUP" ]; then
  echo "ERROR: $BACKUP がすでにあります。鍵を作り直すと、利用者全員が登録し直すことになります" >&2
  exit 1
fi

# 普段使っている鍵束に混ざらないよう、一時ディレクトリで作る
GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'gpgconf --kill gpg-agent; rm -rf "$GNUPGHOME"' EXIT

gpg --batch --quiet --passphrase '' --quick-generate-key 'Akaza APT Repository' ed25519 sign never

umask 077
gpg --batch --armor --export-secret-keys > "$BACKUP"
gh secret set APT_SIGNING_KEY --repo "$REPO" < "$BACKUP"

echo
echo "登録しました。フィンガープリント:"
gpg --batch --with-colons --list-keys 2>/dev/null | awk -F: '/^fpr/{print $10; exit}'
echo
echo "バックアップ: $BACKUP"
echo "パスワードマネージャーなどに移してから、このファイルを消してください。"
echo "なくすと同じ鍵で署名できなくなり、利用者全員が鍵を登録し直すことになります。"
