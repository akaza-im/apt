# Akaza APT リポジトリ

[Akaza](https://github.com/akaza-im/akaza) の .deb を `apt` で配るためのリポジトリです。使い方は <https://akaza-im.github.io/apt/> を見てください。

## 仕組み

1. akaza のリリースが公開されると、akaza 側の workflow が `repository_dispatch` でこのリポジトリを呼びます。
2. `scripts/fetch-debs.sh` が、直近 3 版のリリースから .deb をダウンロードします。
3. `scripts/build-repo.sh` が目録を作り、GPG 鍵で署名します。
4. `scripts/test-repo.sh` で、実際に `apt install` できるかを確かめます。
5. GitHub Pages に公開します。.deb は 100MB を超えるので、git にはコミットしません。

手で公開し直すときは、Actions の Publish を実行します。

## 署名鍵

`scripts/setup-signing-key.sh` で作り、秘密鍵を secret の `APT_SIGNING_KEY` に入れています。公開鍵は、公開のたびに秘密鍵から書き出します。鍵を変えると、利用者全員が登録し直す必要があります。
