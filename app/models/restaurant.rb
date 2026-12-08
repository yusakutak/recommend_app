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

  # 指定したエリアの店か：エリアの語（スペース区切りなら全部）が、住所かアクセス（最寄り駅など）に含まれていればtrue
  # HotPepperのキーワード検索は説明文も対象にするため、「吉祥寺店と同じ味」のように説明文に地名が出てくるだけの
  # 別の地域の店も返ってくる。それをここで除く。エリアが未指定ならtrue
  def in_area?(area)
    terms = area.to_s.split(/[\s　]+/).reject(&:blank?).map { |term| self.class.normalize_for_search(term) }
    return true if terms.empty?

    text = self.class.normalize_for_search([ address, detail[:access] ].compact.join(" "))
    terms.all? { |term| text.include?(term) }
  end

  # 宴会で入れる最大人数（HotPepperの party_capacity）。情報が無ければnil
  def party_capacity
    value = detail[:party_capacity].to_i
    value.positive? ? value : nil
  end

  # 予算の目安（HotPepperの「ディナーの平均予算」。例：3001～4000円）。情報が無ければnil
  def budget_label
    detail[:budget].presence
  end

  # 最寄り駅からのアクセス（例：JR新宿駅東口より徒歩3分）。情報が無ければnil
  def access
    detail[:access].presence
  end

  # 一覧のカードに出す設備のしるし（HotPepperの値が「あり」「あり ：説明文」のものだけ）
  FEATURE_LABELS = { free_drink: "飲み放題", free_food: "食べ放題", private_room: "個室" }.freeze

  def feature_labels
    FEATURE_LABELS.filter_map { |key, label| label if detail[key].to_s.start_with?("あり") }
  end

  # 飲み放題の説明文（例：2時間飲み放題1500円）。「あり」だけで説明が無い店はnil
  def free_drink_note
    feature_note(:free_drink)
  end

  # 食べ放題の説明文。説明が無い店はnil
  def free_food_note
    feature_note(:free_food)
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

  private

  # HotPepperの「あり ：説明文」から説明文だけを取り出す
  def feature_note(key)
    value = detail[key].to_s
    return nil unless value.start_with?("あり")

    value.sub(/\Aあり\s*[:：]?\s*/, "").strip.presence
  end
end
