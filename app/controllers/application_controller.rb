class ApplicationController < ActionController::Base
  # ログイン後はマイページへ（2回目以降の流れ：ホーム → ログイン → マイページ）
  # 新規登録直後の行き先（アンケート）は Users::RegistrationsController#after_sign_up_path_for で決める
  def after_sign_in_path_for(resource)
    mypage_path
  end
end
