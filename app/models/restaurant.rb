class Restaurant < ApplicationRecord
  belongs_to :category
  has_many :reviews, dependent: :destroy
  has_many :visit_histories, dependent: :destroy

  validates :name, presence: true

  # HotPepperから取得した詳細情報（キャッチコピー・予算・営業時間等）をHashで返す
  def detail
    return {} if detail_json.blank?

    JSON.parse(detail_json).symbolize_keys
  rescue JSON::ParserError
    {}
  end

  # こだわり条件に当てはまるか（RecommendScore の加点・印に使う）
  #   free_drink / free_food / private_room … HotPepperの値が「あり」で始まる（例：「あり ：全コース飲み放題」）
  #   smoking_ok      … 喫煙できる席がある（「一部禁煙」「禁煙席なし」）
  #   non_smoking_all … 全面禁煙
  # 古いデータで情報が無い場合は false
  def has_feature?(feature)
    info = detail
    case feature.to_sym
    when :free_drink, :free_food, :private_room
      info[feature.to_sym].to_s.start_with?("あり")
    when :smoking_ok
      HotpepperClient::SMOKING_ALLOWED_VALUES.include?(info[:non_smoking])
    when :non_smoking_all
      info[:non_smoking] == "全面禁煙"
    else
      false
    end
  end

  # 宴会で入れる最大人数（HotPepperの party_capacity）。情報が無ければnil
  def party_capacity
    value = detail[:party_capacity].to_i
    value.positive? ? value : nil
  end

  # キーワード検索の絞り込み用：キーワードの単語が「全部」、店の主な情報のどこかに含まれていればtrue
  # HotPepperのキーワード検索は店ページの説明文全体からあいまいに探すため、
  # 「うに」で「ぎゅうにく」を出す店がヒットするなど、関係ない店が混ざる。それをここで除く
  # 対象：店名・キャッチコピー・ジャンル名・ジャンルの説明・住所・アクセス（エリア名や駅名での検索のため）
  def matches_keyword?(keyword)
    terms = keyword.to_s.split(/[\s　]+/).reject(&:blank?).map { |term| self.class.normalize_for_search(term) }
    return true if terms.empty?

    info = detail
    text = self.class.normalize_for_search(
      [ name, info[:catch], info[:genre_catch], category&.category, address, info[:access] ].compact.join(" ")
    )
    terms.all? { |term| self.class.keyword_pattern(term).match?(text) }
  end

  # 表記ゆれを吸収して比べられる形にする：全角英数字→半角、大文字→小文字（例：「ＢＡＲ」と「bar」）
  # ※カタカナ→ひらがなの変換はしない（「ワギュウニク」が「うに」に一致してしまうため）
  def self.normalize_for_search(text)
    text.to_s.unicode_normalize(:nfkc).downcase
  end

  # キーワード1語を探すための正規表現
  # ひらがな2文字以下の短い語（「うに」「すし」など）は、ひらがなの単語の途中に偶然含まれやすい
  # （「ぎゅ"うに"く」「よ"うに"」）。そこで直前がひらがなの位置では一致させない
  # ただし「お」「ご」が前に付く形（「おすし」「ごはん」）は許す
  def self.keyword_pattern(term)
    escaped = Regexp.escape(term)
    if term.match?(/\A\p{Hiragana}{1,2}\z/)
      /(?<![\p{Hiragana}&&[^おご]])#{escaped}/
    else
      /#{escaped}/
    end
  end
end
