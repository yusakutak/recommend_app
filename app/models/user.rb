class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # フレンド検索用のユーザーID（半角英数字と_、4〜20文字、重複不可、登録後は変更不可）
  validates :user_code,
            presence: { message: "を入力してください" },
            length: { in: 4..20, message: "は4〜20文字で入力してください" },
            format: { with: /\A[a-zA-Z0-9_]+\z/, message: "は半角英数字と_のみ使えます" },
            uniqueness: { case_sensitive: false, message: "はすでに使われています" }
  attr_readonly :user_code

  # ログイン画面の入力欄（ユーザーID・メールアドレスのどちらでもよい）を受け取るための仮の属性
  # DBには保存しない。config/initializers/devise.rb の authentication_keys で使う
  attr_accessor :login

  # ログイン時、Deviseが入力値からユーザーを探すときに呼ぶ
  # 入力がユーザーIDかメールアドレスのどちらかに一致すればそのユーザーとみなす（大文字・小文字は区別しない）
  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    login = conditions.delete(:login).to_s.strip.downcase
    return nil if login.blank?

    where(conditions.to_h)
      .where("LOWER(user_code) = :login OR LOWER(email) = :login", login: login)
      .first
  end

  has_many :preferences
  has_many :categories, through: :preferences
  has_many :feature_preferences, dependent: :destroy
  has_many :active_relationships, class_name:  "Relationship",
                                  foreign_key: "follower_id",
                                  dependent:   :destroy
  has_many :passive_relationships, class_name:  "Relationship",
                                   foreign_key: "followed_id",
                                   dependent:   :destroy
  has_many :following, through: :active_relationships, source: :followed
  has_many :followers, through: :passive_relationships, source: :follower
  has_many :reviews, dependent: :destroy
  has_many :visit_histories, dependent: :destroy
  has_many :group_memberships, dependent: :destroy
  has_many :groups, through: :group_memberships

  # フレンド = 自分発 or 相手発のRelationshipがstatus: acceptedになっている相手
  def friends
    User.where(id: active_relationships.accepted.select(:followed_id))
        .or(User.where(id: passive_relationships.accepted.select(:follower_id)))
  end

  def friend_with?(other_user)
    friends.exists?(other_user.id)
  end

  # 自分宛に届いている承認待ちのフレンド申請（Relationshipそのものを返す）
  def incoming_friend_requests
    passive_relationships.pending.includes(:follower)
  end

  def friend_request_sent_to?(other_user)
    active_relationships.pending.exists?(followed_id: other_user.id)
  end

  def preference_for(category)
    preferences.find_by(category_id: category.id)
  end

  # こだわりアンケートの回答 { "free_drink" => 1, "smoking" => -1, ... }（未回答の項目は0＝どちらでもよい）
  def feature_values
    answered = feature_preferences.pluck(:feature, :value).to_h
    FeaturePreference::FEATURES.keys.to_h { |feature| [ feature, answered.fetch(feature, 0) ] }
  end

  # 訪問したがまだレビューしていない訪問履歴（新しい順・同じ店は1件にまとめる）
  def visits_waiting_for_review
    reviewed_ids = reviews.select(:restaurant_id)
    visit_histories.includes(:restaurant)
                   .where.not(restaurant_id: reviewed_ids)
                   .order(visited_on: :desc, id: :desc)
                   .to_a
                   .uniq(&:restaurant_id)
  end
end
