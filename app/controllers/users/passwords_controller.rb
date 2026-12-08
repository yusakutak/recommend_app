# frozen_string_literal: true

# パスワード再設定（「パスワードを忘れた方」）
# 再設定用のリンクをメールで送る。メールの送信に失敗したとき（送信設定が無い・メールサーバーに
# つながらない等）は、500エラーにせず、画面で案内を出す
class Users::PasswordsController < Devise::PasswordsController
  # 同じIPから大量に再設定メールを送らせない（1時間に5回まで）
  rate_limit to: 5, within: 1.hour, only: :create,
             with: -> { redirect_to new_user_password_path, alert: "再設定の試行回数が多すぎます。しばらくしてからもう一度お試しください。" }

  # メールのリンクを、ログインしたままのブラウザで開いた場合でも再設定の画面を出す
  # （Deviseは標準ではログイン中だと再設定の画面に入れず、別の画面へ移動してしまうため、先にログアウトする）
  prepend_before_action :sign_out_before_reset, only: [ :edit, :update ]

  # メールの送信に失敗したときの例外（接続できない・認証に失敗した・時間切れなど）
  MAIL_DELIVERY_ERRORS = [
    Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::ETIMEDOUT, SocketError,
    Net::OpenTimeout, Net::ReadTimeout, Net::SMTPError, OpenSSL::SSL::SSLError
  ].freeze

  def create
    super
  rescue *MAIL_DELIVERY_ERRORS => e
    Rails.logger.error("パスワード再設定メールの送信に失敗: #{e.class}: #{e.message}")
    redirect_to new_user_password_path,
                alert: "メールを送信できませんでした。時間をおいてもう一度お試しいただくか、研究者（管理者）に連絡してください。"
  end

  private

  def sign_out_before_reset
    sign_out(resource_name) if user_signed_in?
  end
end
