class ApplicationController < ActionController::Base
  # 実験の分析用に、ログイン中のユーザーがアプリを使った日を記録する（1日1回だけDBに書く）
  after_action :record_activity, if: :user_signed_in?

  # ログイン後はマイページへ（2回目以降の流れ：ホーム → ログイン → マイページ）
  # 新規登録直後の行き先（アンケート）は Users::RegistrationsController#after_sign_up_path_for で決める
  def after_sign_in_path_for(resource)
    mypage_path
  end

  private

  def record_activity
    today = UserActivity.today.to_s
    return if session[:active_on] == today

    UserActivity.record!(current_user)
    session[:active_on] = today
  end
end
