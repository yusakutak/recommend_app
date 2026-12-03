# 個人・グループそれぞれに対する飲食店の推薦スコアを計算するサービスクラス
class RecommendScore
  # レビューの★ごとに、そのジャンルのマッチ率を何ポイント動かすか（レビューした本人にだけ反映）
  # ★4・5：似たジャンル（同じジャンル）の店を出しやすくする／★3：変動なし／★1・2：出にくくする
  REVIEW_ADJUSTMENT = { 5 => 10, 4 => 5, 3 => 0, 2 => -5, 1 => -10 }.freeze
  # 1ジャンルあたりの補正の上限（レビューが重なっても±20ポイントまで）
  MAX_REVIEW_ADJUSTMENT = 20
  # 個人向けのおすすめで「好きなジャンル」として検索に使う最低マッチ率（アンケート3＝60%相当）
  MIN_RATE_FOR_SEARCH = 60

  # こだわりアンケートで希望した条件に当てはまる店を、並び順の上で何ポイント分上げるか（1条件あたり）
  # ・個人：マッチ率に +10 したのと同じ位置に並ぶ（アンケート1段階＝20ポイントの半分）
  # ・グループ：グループスコアに +0.5 したのと同じ位置に並ぶ（同じく1段階＝1.0の半分）
  # ※画面に出すマッチ率・スコアそのものは変えない（H4の分析でジャンルの好みだけを見られるように）
  FEATURE_BONUS_RATE = 10
  FEATURE_BONUS_GROUP_SCORE = 0.5

  # 店の特徴（Restaurant#has_feature? のキー）=> 画面に出す印
  FEATURE_BADGES = {
    free_drink: "飲み放題あり",
    free_food: "食べ放題あり",
    private_room: "個室あり",
    smoking_ok: "喫煙席あり",
    non_smoking_all: "全面禁煙"
  }.freeze

  # こだわりアンケートの回答から、上に出したい店の特徴を決める（個人）
  # 例：{ "free_drink" => 1, "smoking" => -1 } → [:free_drink, :non_smoking_all]
  def self.wanted_features(feature_values)
    wanted = []
    %w[free_drink free_food private_room].each do |feature|
      wanted << feature.to_sym if feature_values[feature] == 1
    end
    wanted << :smoking_ok if feature_values["smoking"] == 1
    wanted << :non_smoking_all if feature_values["smoking"] == -1
    wanted
  end

  # グループ版：メンバーの半数以上が「あると嬉しい」なら上に出す
  # たばこは、1人でも「煙は苦手」がいれば全面禁煙の店を上に出す（喫煙希望より優先＝誰も我慢させない）
  def self.wanted_features_for_group(members)
    values_list = members.map(&:feature_values)
    half = members.size / 2.0
    wanted = []
    %w[free_drink free_food private_room].each do |feature|
      wanted << feature.to_sym if values_list.count { |values| values[feature] == 1 } >= half
    end
    if values_list.any? { |values| values["smoking"] == -1 }
      wanted << :non_smoking_all
    elsif values_list.count { |values| values["smoking"] == 1 } >= half
      wanted << :smoking_ok
    end
    wanted
  end

  # 店が当てはまる希望条件の印（例：["飲み放題あり", "個室あり"]）
  def self.matched_badges(restaurant, wanted)
    wanted.select { |feature| restaurant.has_feature?(feature) }.map { |feature| FEATURE_BADGES.fetch(feature) }
  end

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
  # 並び順：マッチ率＋こだわりの加点（希望条件1つにつき+10相当）が高い順
  # 戻り値：[[飲食店, マッチ率(%), 補正ポイント, こだわりの印], ...]
  def self.recommend_for_user(user, conditions, how_many = 12, genres: 3, per_genre: 10)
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

    wanted = wanted_features(user.feature_values)
    good_restaurants = []
    restaurants.each do |restaurant|
      rate = match_rate(user, restaurant, adjustments)
      next if rate.nil?

      badges = matched_badges(restaurant, wanted)
      good_restaurants << [ restaurant, rate, adjustments[restaurant.category_id].to_i, badges ]
    end

    # 同じ順位の中ではランダムな順にする（毎回同じ店ばかりにならないように）
    sorted = good_restaurants.shuffle.sort_by do |_restaurant, rate, _adjustment, badges|
      -(rate + FEATURE_BONUS_RATE * badges.size)
    end
    sorted.first(how_many)
  end

  # グループ向け：論文第4章の計算式 R(G,c) = A_c / (1 + σ_c) で
  # 1つのジャンル分のスコアを計算する（最小不幸度フィルタに該当する場合は0）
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

    average / (1 + stddev)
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
  # 並び順：グループスコア＋こだわりの加点（メンバーの希望条件1つにつき+0.5相当）が高い順
  # 戻り値：[[飲食店, そのジャンルのグループスコア, こだわりの印], ...]
  def self.recommend_restaurants_for_group(group, conditions, genres: 3, per_genre: 8)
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

    wanted = wanted_features_for_group(group.users)
    results = []
    restaurants.each do |restaurant|
      score = score_by_category_id[restaurant.category_id]
      results << [ restaurant, score, matched_badges(restaurant, wanted) ] if score
    end

    # sort_byは安定ソートではないので、元の並び順(index)も比較に含めてHotPepperの並びを保つ
    results.each_with_index.sort_by do |(_restaurant, score, badges), index|
      [ -(score + FEATURE_BONUS_GROUP_SCORE * badges.size), index ]
    end.map(&:first)
  end
end
