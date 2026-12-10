class ApplicationController < ActionController::Base
  # 実験の分析用に、ログイン中のユーザーがアプリを使った日を記録する（1日1回だけDBに書く）
  after_action :record_activity, if: :user_signed_in?

  # ログイン後はマイページへ（2回目以降の流れ：ホーム → ログイン → マイページ）
  # 新規登録直後の行き先（アンケート）は Users::RegistrationsController#after_sign_up_path_for で決める
  def after_sign_in_path_for(resource)
    mypage_path
  end

  helper_method :back_path

  private

  # 店のページを開く前にいた画面（グループのおすすめ・マイページ・検索結果）のパス
  # 店のページ → 訪問の記録 → レビュー と引き継いで、元の画面に戻れるようにする
  # 外のサイトへ飛ばされないよう、アプリの中のパス（"/" で始まり "//" で始まらない）だけ受け付ける
  def back_path
    path = params[:back].to_s
    path if path.match?(%r{\A/(?![/\\])}) && path.length <= 2000
  end

  def record_activity
    today = UserActivity.today.to_s
    return if session[:active_on] == today

    UserActivity.record!(current_user)
    session[:active_on] = today
  end
end
