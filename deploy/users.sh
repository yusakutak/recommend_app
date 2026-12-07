#!/bin/bash
# 本番DBの中身をまとめて表示する（読み取り専用）
cd ~/recommend_app
docker compose -f deploy/compose.yml --env-file deploy/.env exec -T app sqlite3 -readonly -header -column storage/production.sqlite3 "
SELECT '=== 全体の件数 ===' AS '';
SELECT (SELECT COUNT(*) FROM users) AS 登録者, (SELECT COUNT(DISTINCT user_id) FROM preferences) AS アンケート回答済み,
       (SELECT COUNT(*) FROM reviews) AS レビュー, (SELECT COUNT(*) FROM visit_histories) AS 訪問記録, (SELECT COUNT(*) FROM groups) AS グループ;

SELECT '=== ユーザーごと ===' AS '';
SELECT u.id, u.user_code AS ユーザーID, datetime(u.created_at, '+9 hours') AS 登録日時,
       CASE WHEN u.research_consented_at IS NULL THEN '未' ELSE datetime(u.research_consented_at, '+9 hours') END AS 研究同意,
       u.sign_in_count AS ログイン回数, datetime(u.current_sign_in_at, '+9 hours') AS 最終ログイン,
       (SELECT COUNT(*) FROM user_activities a WHERE a.user_id = u.id) AS 利用日数,
       (SELECT MAX(a.used_on) FROM user_activities a WHERE a.user_id = u.id) AS 最終利用日,
       (SELECT COUNT(*) FROM preferences p WHERE p.user_id = u.id) AS 回答数,
       (SELECT COUNT(*) FROM reviews r WHERE r.user_id = u.id) AS レビュー数,
       (SELECT COUNT(*) FROM visit_histories v WHERE v.user_id = u.id) AS 訪問数,
       (SELECT group_concat(g.name, '、') FROM group_memberships m JOIN groups g ON g.id = m.group_id WHERE m.user_id = u.id) AS 所属グループ
FROM users u ORDER BY u.id;

SELECT '=== グループ ===' AS '';
SELECT g.id, g.name AS グループ名, datetime(g.created_at, '+9 hours') AS 作成日時,
       (SELECT group_concat(u.user_code, '、') FROM group_memberships m JOIN users u ON u.id = m.user_id WHERE m.group_id = g.id) AS メンバー
FROM groups g ORDER BY g.id;

SELECT '=== レビュー ===' AS '';
SELECT u.user_code AS ユーザーID, s.name AS 店名, r.rating AS 総合, r.taste_rating AS 味, r.speed_rating AS 速さ, r.atmosphere_rating AS 雰囲気,
       datetime(r.created_at, '+9 hours') AS 投稿日時
FROM reviews r JOIN users u ON u.id = r.user_id JOIN restaurants s ON s.id = r.restaurant_id ORDER BY r.id;"
