#!/bin/bash
# 本番DB（SQLite）のバックアップを ~/backups に作り、14日より古いものを消す
# setup_server.sh が毎日3時に実行されるよう設定する。手動でもいつでも実行してよい
set -euo pipefail
# バックアップには個人情報（メールアドレス等）が入るので、自分以外は読めないようにする
umask 077

BACKUP_DIR="$HOME/backups"
STAMP=$(date +%Y%m%d-%H%M%S)
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

cd "$HOME/recommend_app"
# 動いているアプリを止めずに、SQLiteの機能で安全にコピーする
docker compose -f deploy/compose.yml --env-file deploy/.env exec -T app \
  bin/rails runner "ActiveRecord::Base.connection.execute(%q(VACUUM INTO '/rails/storage/backup.sqlite3'))"
docker compose -f deploy/compose.yml --env-file deploy/.env cp app:/rails/storage/backup.sqlite3 "$BACKUP_DIR/production-$STAMP.sqlite3"
docker compose -f deploy/compose.yml --env-file deploy/.env exec -T app rm -f /rails/storage/backup.sqlite3

find "$BACKUP_DIR" -name "production-*.sqlite3" -mtime +14 -delete
echo "$(date) バックアップ完了: production-$STAMP.sqlite3"
