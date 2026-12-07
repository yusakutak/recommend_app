#!/bin/bash
# パスワード再設定メールの送信用アカウント（Gmail）を設定する
# 使い方：サーバーに入って  bash set_smtp.sh  と入力し、聞かれた内容を入力する
set -euo pipefail
APP="$HOME/recommend_app"
ENV_FILE="$APP/deploy/.env"

if [ ! -w "$ENV_FILE" ]; then
  echo "エラー：$ENV_FILE に書き込めません。"
  echo "ブラウザのSSHではなく、手元のPCから  gcloud compute ssh recommend-app --zone us-west1-b  で入ってから実行してください。"
  exit 1
fi

read -r -p "送信用のGmailアドレス: " U
read -r -s -p "アプリパスワード（16文字。スペースは入っていても可）: " P
echo
P="${P// /}"

if [[ "$U" != *@* ]]; then echo "エラー：メールアドレスの形になっていません。もう一度実行してください。"; exit 1; fi
if [ "${#P}" -ne 16 ]; then echo "エラー：アプリパスワードが16文字ではありません（${#P}文字）。もう一度実行してください。"; exit 1; fi

# 以前の SMTP_ 行があれば消してから書き込む
sed -i '/^SMTP_USERNAME=/d; /^SMTP_PASSWORD=/d' "$ENV_FILE"
printf 'SMTP_USERNAME=%s\nSMTP_PASSWORD=%s\n' "$U" "$P" >> "$ENV_FILE"
chmod 600 "$ENV_FILE"
echo "設定ファイルに保存しました。アプリを再起動します..."

cd "$APP"
D="docker compose -f deploy/compose.yml --env-file deploy/.env"
$D up -d >/dev/null 2>&1
sleep 20

echo "テストメールを送ります（送信用アドレス自身に1通）..."
$D exec -T app bin/rails runner '
to = ENV["SMTP_USERNAME"]
begin
  ActionMailer::Base.mail(to: to, from: to, subject: "【今日の食事決めたろう】メール送信テスト", body: "メール送信の設定ができました。").deliver_now
  puts "成功：テストメールを送りました。受信トレイを確認してください。"
rescue => e
  puts "失敗：#{e.class}（アドレスかアプリパスワードが違う可能性があります。もう一度 bash set_smtp.sh を実行してください）"
end' 2>&1 | grep -v warning
