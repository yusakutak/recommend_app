# 個人・グループそれぞれに対する飲食店の推薦スコアを計算するサービスクラス
class RecommendScore
  # レビューの★ごとに、そのジャンルのマッチ率を何ポイント動かすか（レビューした本人にだけ反映）
  # ★4・5：似たジャンル（同じジャンル）の店を出しやすくする／★3：変動なし／★1・2：出にくくする
  REVIEW_ADJUSTMENT = { 5 => 10, 4 => 5, 3 => 0, 2 => -5, 1 => -10 }.freeze
  # 1ジャンルあたりの補正の上限（レビューが重なっても±20ポイントまで）
  MAX_REVIEW_ADJUSTMENT = 20
  # 個人向けのおすすめで「好きなジャンル」として検索に使う最低マッチ率（アンケート3＝60%相当）
  MIN_RATE_FOR_SEARCH = 60
  # グループスコア R(G,c) = A_c − λσ_c の λ（好みのばらつきをどれだけ差し引くか）
  # 0.5：ばらつきが1.0（例：4と2に割れる）なら平均から0.5（アンケート半段階）を差し引く
  GROUP_STDDEV_WEIGHT = 0.5
  # 指定エリアの外の店を除くと件数が減るので、1ジャンルあたり多めに取得する
  PER_GENRE_FOR_USER = 15
  PER_GENRE_FOR_GROUP = 12

  # ユーザーのレビューから、ジャンルごとの補正値を計算する
  # 戻り値：{ category_id => 補正ポイント }（レビューが無いジャンルは含まない）
  def self.review_adjustments(user)
    totals = Hash.new(0)
    user.reviews.includes(:restaurant).each do |review|
      totals[review.restaurant.category_id] += REVIEW_ADJUSTMENT.fetch(review.rating, 0)
    end
    totals.transform_values { |value| value.clamp(-MAX_REVIEW_ADJUSTMENT, MAX_REVIEW_ADJUSTMENT) }
  end

  # アンケートの評価とレビュー補正から、あるジャンルのマッチ率(%)を計算する
  # 未回答、または「1（嫌い・アレルギー）」の場合はnil（レビューが良くても候補にしない）
  def self.rate_for_preference(preference, adjustment)
    return nil if preference.nil? || preference.preference.nil?
    return nil if preference.preference <= 1

    (preference.preference * 20 + adjustment.to_i).clamp(0, 100)
  end

  def self.match_rate(user, restaurant, adjustments = review_adjustments(user))
    preference = user.preference_for(restaurant.category)
    rate_for_preference(preference, adjustments[restaurant.category_id])
  end

  # 個人向け：好みの上位ジャンル（レビュー補正込み）について、指定エリア（conditions）の飲食店を
  # HotPepperから探し、マッチ率が高い順に返す
  # conditions：検索条件フォームの値（keyword / budget_code / features / time / party_size）
  #   ジャンルは条件として受け取らず、本人の好みから選ぶ
  # 戻り値：[[飲食店, マッチ率(%), 補正ポイント], ...]
  def self.recommend_for_user(user, conditions, how_many = 12, genres: 3, per_genre: PER_GENRE_FOR_USER)
    adjustments = review_adjustments(user)

    # マッチ率が60%以上のジャンルから、高い順に選ぶ（同じマッチ率の中ではランダム）
    # レビューで★4・5を付けたジャンルは上がりやすく、★1・2を付けたジャンルは選ばれにくくなる
    candidates = []
    user.preferences.includes(:category).each do |preference|
      rate = rate_for_preference(preference, adjustments[preference.category_id])
      candidates << [ preference.category, rate ] if rate && rate >= MIN_RATE_FOR_SEARCH
    end
    top_categories = candidates.shuffle.sort_by { |_category, rate| -rate }.first(genres).map(&:first)

    return [] if top_categories.empty?

    restaurants = HotpepperClient.import_and_search(
      **conditions.except(:genre_codes),
      genre_codes: top_categories.map(&:code),
      count: per_genre
    )

    good_restaurants = []
    restaurants.each do |restaurant|
      # 説明文にエリア名が出てくるだけの、別の地域の店を除く（Restaurant#in_area?）
      next unless restaurant.in_area?(conditions[:keyword])

      rate = match_rate(user, restaurant, adjustments)
      next if rate.nil?

      good_restaurants << [ restaurant, rate, adjustments[restaurant.category_id].to_i ]
    end

    # 同じマッチ率の中ではランダムな順にする（毎回同じ店ばかりにならないように）
    sorted = good_restaurants.shuffle.sort_by { |_restaurant, rate, _adjustment| -rate }
    sorted.first(how_many)
  end

  # グループ向け：計算式 R(G,c) = A_c − λσ_c（λ = GROUP_STDDEV_WEIGHT）で
  # 1つのジャンル分のスコアを計算する（最小不幸度フィルタに該当する場合は0）
  #   A_c：メンバーのスコアの平均、σ_c：標準偏差（好みのばらつき）
  # 以前は A_c / (1 + σ_c) としていたが、ばらつきの影響が強すぎ、
  # 全員が「どちらでもない」（3,3,3 → 3.0）が全員が好き（5,4,4 → 2.95）より上になってしまったため変更した
  #
  # 各メンバーのスコアは「レビュー補正込みのマッチ率 ÷ 20」（1〜5段階に戻した値）
  #   ・レビューが無ければアンケートの回答そのまま（例：4 → 4.0）
  #   ・★5のレビューで+10ポイント → +0.5（例：4 → 4.5）、★1で-10ポイント → -0.5
  # adjustments_by_user_id：{ ユーザーID => review_adjustments の結果 }（省略時はレビュー補正なし）
  def self.group_score_for_category(members, category, adjustments_by_user_id = {})
    scores = []

    members.each do |member|
      preference = member.preference_for(category)
      adjustment = adjustments_by_user_id.fetch(member.id, {})[category.id]
      rate = rate_for_preference(preference, adjustment)
      # 最小不幸度フィルタ：誰か1人でも未回答、または「嫌い・アレルギー（1）」なら候補にしない
      # （レビューで★5を付けていても、アンケートで1と答えたジャンルは除外したまま）
      return 0 if rate.nil?
      scores << rate / 20.0
    end

    sum = 0
    scores.each do |score|
      sum = sum + score
    end
    average = sum.to_f / scores.length

    sum_of_squares = 0
    scores.each do |score|
      difference = score - average
      sum_of_squares = sum_of_squares + difference * difference
    end
    variance = sum_of_squares / scores.length
    stddev = Math.sqrt(variance)

    average - GROUP_STDDEV_WEIGHT * stddev
  end

  # グループ向け：全ジャンルのスコアを計算して、高い順に並べる
  # 戻り値：[[ジャンル, スコア], [ジャンル, スコア], ...]
  def self.recommend_for_group(group)
    members = group.users
    results = []

    # 各メンバーのレビュー補正を、ジャンルごとに計算し直さないよう最初に1回だけ求めておく
    adjustments_by_user_id = members.to_h { |member| [ member.id, review_adjustments(member) ] }

    Category.all.each do |category|
      score = group_score_for_category(members, category, adjustments_by_user_id)
      if score > 0
        results << [ category, score ]
      end
    end

    sorted = results.sort_by { |pair| pair[1] }
    sorted.reverse
  end

  # グループ向け：スコア上位ジャンルについて、指定エリア（conditions）の飲食店をHotPepperから探す
  # ジャンルごとに問い合わせるので、最大で genres × per_genre 件になる
  # 戻り値：[[飲食店, そのジャンルのグループスコア], ...]（スコアが高いジャンルの店ほど前）
  def self.recommend_restaurants_for_group(group, conditions, genres: 3, per_genre: PER_GENRE_FOR_GROUP)
    top = recommend_for_group(group).first(genres)
    return [] if top.empty?

    score_by_category_id = {}
    top.each do |category, score|
      score_by_category_id[category.id] = score
    end

    restaurants = HotpepperClient.import_and_search(
      **conditions.except(:genre_codes),
      genre_codes: top.map { |category, _score| category.code },
      count: per_genre
    )

    results = []
    restaurants.each do |restaurant|
      next unless restaurant.in_area?(conditions[:keyword]) # 別の地域の店を除く

      score = score_by_category_id[restaurant.category_id]
      results << [ restaurant, score ] if score
    end

    # sort_byは安定ソートではないので、元の並び順(index)も比較に含めてHotPepperの並びを保つ
    results.each_with_index.sort_by { |(_restaurant, score), index| [ -score, index ] }.map(&:first)
  end
end
