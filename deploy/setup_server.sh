#!/bin/bash
# 新しく作ったVM（Ubuntu 24.04）で最初に1回だけ実行する初期設定
#   1. スワップ2GBを作る（e2-microはメモリ1GBなので、Dockerのビルドで足りなくなるのを防ぐ）
#   2. Docker をインストールする
#   3. 毎日3時にDBをバックアップする設定を入れる
set -euo pipefail

if [ ! -f /swapfile ]; then
  echo "== スワップを作成します"
  sudo fallocate -l 2G /swapfile
  sudo chmod 600 /swapfile
  sudo mkswap /swapfile
  sudo swapon /swapfile
  echo "/swapfile none swap sw 0 0" | sudo tee -a /etc/fstab
fi

if ! command -v docker > /dev/null; then
  echo "== Docker をインストールします"
  curl -fsSL https://get.docker.com | sudo sh
fi
# Dockerが入っていても、このユーザーがdockerグループに入っていなければ追加する
if ! id -nG "$USER" | grep -qw docker; then
  sudo usermod -aG docker "$USER"
fi

echo "== Artifact Registry からイメージを取得できるようにします"
gcloud auth configure-docker us-west1-docker.pkg.dev --quiet

echo "== DBの毎日バックアップを設定します（~/backups に14日分）"
mkdir -p "$HOME/backups"
CRON_LINE="0 3 * * * bash $HOME/recommend_app/deploy/backup_db.sh >> $HOME/backups/backup.log 2>&1"
# crontabが空のときは crontab -l / grep が失敗するので、|| true で止まらないようにする
{ crontab -l 2>/dev/null | grep -v backup_db.sh || true; echo "$CRON_LINE"; } | crontab -

echo "== 完了しました。一度ログアウトして再接続すると docker コマンドが使えるようになります"
