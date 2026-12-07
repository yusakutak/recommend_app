# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  before_action :configure_sign_up_params, only: [ :create ]
  before_action :configure_account_update_params, only: [ :update ]

  # 同じIPからの大量アカウント作成を防ぐ（1時間に10件まで）
  rate_limit to: 10, within: 1.hour, only: :create,
             with: -> { redirect_to new_user_registration_path, alert: "登録の試行回数が多すぎます。しばらくしてからもう一度お試しください。" }

  # GET /resource/sign_up
  # def new
  #   super
  # end

  # POST /resource
  # def create
  #   super
  # end

  # GET /resource/edit
  # def edit
  #   super
  # end

  # PUT /resource
  # def update
  #   super
  # end

  # DELETE /resource
  # def destroy
  #   super
  # end

  # GET /resource/cancel
  # Forces the session data which is usually expired after sign
  # in to be expired now. This is useful if the user wants to
  # cancel oauth signing in/up in the middle of the process,
  # removing all OAuth session data.
  # def cancel
  #   super
  # end

  protected

  # フォームの「ユーザーID」「メールアドレス」欄をDeviseの登録処理で受け取れるように許可する
  # ※ログインの入力欄を :login にしたため、Deviseは email を自動では許可しなくなっている
  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :user_code, :email, :research_consent ])
  end

  # 画面からの新規登録では、研究への協力の同意（チェック）を必須にする
  def build_resource(hash = {})
    super
    resource.research_consent_required = true if action_name == "create"
  end

  # アカウント編集ではメールアドレス・パスワードのみ変更できる（ユーザーIDは変更不可）
  def configure_account_update_params
    devise_parameter_sanitizer.permit(:account_update, keys: [ :email ])
  end

  # 新規登録の直後は、おすすめに必要なアンケートへ案内する（回答・保存するとマイページへ進む）
  # 2回目以降はログイン → マイページ（ApplicationController#after_sign_in_path_for）
  def after_sign_up_path_for(resource)
    form_path(welcome: 1)
  end

  # The path used after sign up for inactive accounts.
  # def after_inactive_sign_up_path_for(resource)
  #   super(resource)
  # end
end
