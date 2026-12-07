#!/bin/bash
# アンケートの回答（ユーザー × ジャンルの好み 1〜5）を表示する（読み取り専用）
cd ~/recommend_app
docker compose -f deploy/compose.yml --env-file deploy/.env exec -T app sqlite3 -readonly -header -column storage/production.sqlite3 "
SELECT u.user_code AS ユーザーID, c.category AS ジャンル, p.preference AS 好み
FROM preferences p JOIN users u ON u.id = p.user_id JOIN categories c ON c.id = p.category_id
ORDER BY u.id, p.preference DESC, c.id;"
