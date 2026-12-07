class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  # :trackable は実験の分析用（ログイン回数・日時）。IPアドレスは記録しない（update_tracked_fields を参照）
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :trackable

  # 新規登録の画面で「研究への協力に同意する」にチェックしてもらう（Users::RegistrationsController が必須にする）
  # チェックされていれば、同意した日時を research_consented_at に保存する
  attr_accessor :research_consent, :research_consent_required
  validates :research_consent, acceptance: { allow_nil: false, message: "（研究への協力への同意）にチェックしてください" },
                               on: :create, if: :research_consent_required
  before_create { self.research_consented_at ||= Time.current if research_consent.to_s == "1" }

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
    # 画面ではユーザーIDを「@taro_123」のように表示しているので、@を付けて入力されても受け付ける
    login = conditions.delete(:login).to_s.strip.delete_prefix("@").downcase
    return nil if login.blank?

    where(conditions.to_h)
      .where("LOWER(user_code) = :login OR LOWER(email) = :login", login: login)
      .first
  end

  has_many :preferences
  has_many :categories, through: :preferences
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
  has_many :user_activities, dependent: :delete_all

  # Devise trackable の記録処理を上書きし、ログイン回数と日時だけを残す（IPアドレスは個人情報なので保存しない）
  def update_tracked_fields(_request)
    now = Time.current
    self.last_sign_in_at = current_sign_in_at || now
    self.current_sign_in_at = now
    self.sign_in_count = sign_in_count.to_i + 1
  end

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
