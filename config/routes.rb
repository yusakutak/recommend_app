Rails.application.routes.draw do
  devise_for :users, controllers: {
    # ログイン・ログアウト
    sessions: "users/sessions",
    # 新規登録・ユーザー編集
    registrations: "users/registrations",
    # パスワード再設定（メールが送れなかったときに案内を出す）
    passwords: "users/passwords",

    confirmations: "users/confirmations"
  }


  resources :users, only: [ :show ]

  # マイページの表示
  get   "/mypage", to: "survey#mypage"

  # アンケートの表示・更新
  get   "/form", to: "survey#form"
  patch "/form", to: "survey#update_preferences", as: nil

  # 友達の表示
  get   "/friends", to: "survey#friends"

  # 友達申請の作成・削除・承認
  resources :relationships, only: [ :create, :destroy ] do
    member do
      patch :accept
    end
  end

  # グループの作成・表示
  get    "/groups",     to: "survey#groups"
  post   "/groups",     to: "groups#create"
  get   "/groups/:id", to: "survey#group", as: :group

  # 飲食店の検索・表示
  get   "/search",          to: "survey#search"
  get   "/restaurants/:id", to: "survey#restaurant", as: :restaurant

  # 「この店に行った」の記録
  post  "/restaurants/:restaurant_id/visit", to: "visit_histories#create", as: :restaurant_visit

  # 飲食店の履歴の表示
  get   "/visit_histories",     to: "survey#visit_histories"
  get   "/visit_histories/:id", to: "survey#visit_history", as: :visit_history

  # レビューの投稿・更新（訪問履歴から）
  post  "/visit_histories/:visit_history_id/review", to: "reviews#create", as: :visit_history_review

  # 研究へのご協力のお願い（同意の説明）
  get   "/research", to: "survey#research"

  root "survey#home"
end
