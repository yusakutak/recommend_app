class Review < ApplicationRecord
  belongs_to :user
  belongs_to :restaurant

  # 項目別評価（キー => 表示名）。各項目に「<キー>_rating」（★1〜5）と「<キー>_comment」がある
  ASPECTS = {
    taste: "味",
    speed: "スピード",
    atmosphere: "雰囲気"
  }.freeze

  COMMENT_MAX_LENGTH = 200

  validates :rating, presence: { message: "（★）を選んでください" }, inclusion: { in: 1..5, message: "は1〜5で選んでください" }
  validates :restaurant_id, uniqueness: { scope: :user_id }

  ASPECTS.each_key do |aspect|
    validates :"#{aspect}_rating", inclusion: { in: 1..5, message: "は1〜5で選んでください" }, allow_nil: true
    validates :"#{aspect}_comment", length: { maximum: COMMENT_MAX_LENGTH, message: "は#{COMMENT_MAX_LENGTH}文字以内で入力してください" }
  end

  def aspect_rating(aspect)
    public_send(:"#{aspect}_rating")
  end

  def aspect_comment(aspect)
    public_send(:"#{aspect}_comment")
  end

  # 項目別の★かコメントが1つでも入っているか
  def any_aspect?
    ASPECTS.each_key.any? { |aspect| aspect_rating(aspect).present? || aspect_comment(aspect).present? }
  end
end
