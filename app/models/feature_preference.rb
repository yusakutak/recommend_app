# アンケートの「こだわり」への回答（1人1項目につき1件）
# ジャンルの好み（Preference）と違い、マッチ率には入れない。
# おすすめの「並び順」を少し上げることと、店に「飲み放題あり」などの印を出すことだけに使う（RecommendScore 参照）
class FeaturePreference < ApplicationRecord
  belongs_to :user

  # 項目 => 質問文と選択肢（値 => 表示名）
  # 1 と -1 の意味は項目ごとに違う。たばこだけは -1（煙は苦手）にも意味があり、全面禁煙の店を上げる
  FEATURES = {
    "free_drink" => {
      label: "飲み放題",
      question: "飲み放題はあった方がいいですか？",
      choices: { 1 => "あると嬉しい", 0 => "どちらでもよい", -1 => "いらない" }
    },
    "free_food" => {
      label: "食べ放題",
      question: "食べ放題はあった方がいいですか？",
      choices: { 1 => "あると嬉しい", 0 => "どちらでもよい", -1 => "いらない" }
    },
    "private_room" => {
      label: "個室",
      question: "個室はあった方がいいですか？",
      choices: { 1 => "あると嬉しい", 0 => "どちらでもよい", -1 => "いらない" }
    },
    "smoking" => {
      label: "たばこ",
      question: "たばこについて当てはまるものは？",
      choices: { 1 => "喫煙席が欲しい", 0 => "どちらでもよい", -1 => "煙は苦手" }
    }
  }.freeze

  validates :feature, inclusion: { in: FEATURES.keys }, uniqueness: { scope: :user_id }
  validates :value, inclusion: { in: [ -1, 0, 1 ] }
end
