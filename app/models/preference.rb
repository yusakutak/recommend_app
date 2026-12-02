class Preference < ApplicationRecord
  belongs_to :user
  belongs_to :category
  validates :user, presence: true
  validates :category, presence: true
  # アンケートの選択肢（5:大好き〜1:嫌い・アレルギー）以外の値は保存しない
  validates :preference, inclusion: { in: 1..5 }
end
