#!/bin/bash
# 本番DBを読み取り専用で開く（見やすい表示つき）。抜けるときは .quit
cd ~/recommend_app
docker compose -f deploy/compose.yml --env-file deploy/.env exec app sqlite3 -readonly -header -column storage/production.sqlite3 "$@"
