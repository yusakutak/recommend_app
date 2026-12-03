class SurveyController < ApplicationController
  before_action :authenticate_user!, except: [ :home ]

  PREFERENCE_LABELS = {
    5 => "大好き",
    4 => "まあ好き",
    3 => "どちらでもない",
    2 => "あまり好きではない",
    1 => "嫌い・アレルギー"
  }.freeze

  def home
  end

  def mypage
    @answered_count = current_user.preferences.count
    @total_categories = Category.count
    @top_preferences = current_user.preferences.includes(:category).order(preference: :desc).limit(5)
    @friends_count = current_user.friends.count
    @groups_count = current_user.groups.count
    @visits_waiting_for_review = current_user.visits_waiting_for_review.first(3)

    # エリアが指定されたときだけHotPepperに問い合わせる
    # 未指定のときは nil のままにして、画面でエリア指定を促す
    # ジャンルは本人の好み（アンケート＋レビュー）からアプリが選ぶので、条件としては受け取らない
    @conditions = search_conditions.merge(genre_codes: [])
    @recommended_restaurants = nil
    if location_given?(@conditions)
      begin
        @recommended_restaurants = RecommendScore.recommend_for_user(current_user, @conditions)
      rescue HotpepperClient::ApiError => e
        flash.now[:alert] = "飲食店検索でエラーが発生しました: #{e.message}"
        @recommended_restaurants = []
      end
    end
  end

  def form
    @categories = Category.all.order(:id)
    @preferences_by_category_id = current_user.preferences.index_by(&:category_id)
    @feature_values = current_user.feature_values
    # 新規登録直後（welcome=1）は、はじめての方向けの案内を出し、保存後はマイページへ進める
    @welcome = params[:welcome].present?
  end

  def update_preferences
    (params[:preferences] || {}).each do |category_id, value|
      next if value.blank?

      preference = current_user.preferences.find_or_initialize_by(category_id: category_id)
      preference.update(preference: value)
    end

    # こだわり（飲み放題・食べ放題・個室・たばこ）。一覧に無い項目・値は FeaturePreference のバリデーションで弾く
    (params[:feature_preferences] || {}).each do |feature, value|
      next unless FeaturePreference::FEATURES.key?(feature)

      feature_preference = current_user.feature_preferences.find_or_initialize_by(feature: feature)
      feature_preference.update(value: value.to_i)
    end

    if params[:welcome].present?
      # 新規登録 → アンケート → マイページ の流れ
      redirect_to mypage_path, notice: "アンケートの回答ありがとうございます。あなたの好みに合わせたおすすめを表示できるようになりました。"
    else
      redirect_to form_path, notice: "アンケート結果を保存しました。"
    end
  end

  def friends
    @friends = current_user.friends.includes(:preferences)
    @incoming_requests = current_user.incoming_friend_requests
  end

  def groups
    @groups = current_user.groups.includes(:users)
    @friends = current_user.friends
  end

  def group
    @group = current_user.groups.find_by(id: params[:id])
    redirect_to groups_path, alert: "グループが見つかりませんでした。" and return if @group.nil?

    @ranked_categories = RecommendScore.recommend_for_group(@group).first(3)

    # ジャンルはメンバーの好みからアプリが選ぶので、条件としては受け取らない
    @conditions = search_conditions.merge(genre_codes: [])
    # 人数は、最初に開いたとき（人数欄を送っていないとき）はメンバー数を入れておく
    # 人数欄を空にして送った場合は「人数指定なし」として扱う
    @conditions[:party_size] = @group.users.size unless params.key?(:party_size)

    @recommended_restaurants = nil
    if location_given?(@conditions)
      begin
        @recommended_restaurants = RecommendScore.recommend_restaurants_for_group(@group, @conditions)
      rescue HotpepperClient::ApiError => e
        flash.now[:alert] = "飲食店検索でエラーが発生しました: #{e.message}"
        @recommended_restaurants = []
      end
    end
  end

  # キーワード検索で、HotPepperから多めに取ってくる件数と、絞り込み後に表示する最大件数
  # （関係ない店を除くと件数が減るので、最初に多めに取っておく。HotPepperの上限は1回100件）
  SEARCH_FETCH_COUNT_WITH_KEYWORD = 50
  SEARCH_MAX_RESULTS = 30

  def search
    # 検索画面だけは、エリアなどの共通条件に加えて「キーワード（店名・料理名など）」も使える
    @keyword = params[:keyword].to_s.strip
    @conditions = search_conditions
    @searched = @keyword.present? || @conditions[:keyword].present? || @conditions[:genre_codes].any?

    if @searched
      begin
        # HotPepperにはエリアとキーワードをまとめて渡す（両方を含む店を探してくれる）
        restaurants = HotpepperClient.import_and_search(
          **@conditions,
          keyword: [ @conditions[:keyword], @keyword ].compact_blank.join(" ").presence,
          count: @keyword.present? ? SEARCH_FETCH_COUNT_WITH_KEYWORD : 20
        )
      rescue HotpepperClient::ApiError => e
        flash.now[:alert] = "飲食店検索でエラーが発生しました: #{e.message}"
        restaurants = []
      end

      # HotPepperはキーワードを店ページの説明文全体からあいまいに探すので、関係ない店が混ざる
      # （例：「うに」で「ぎゅうにく」を出す店）。店名・キャッチコピー・ジャンル・住所などに
      # キーワードを含む店だけを残す（Restaurant#matches_keyword?）
      restaurants = restaurants.select { |restaurant| restaurant.matches_keyword?(@keyword) } if @keyword.present?
      @restaurants = restaurants.first(SEARCH_MAX_RESULTS)
    else
      @restaurants = []
    end
  end

  def restaurant
    @restaurant = Restaurant.includes(:category, reviews: :user).find_by(id: params[:id])
    redirect_to search_path, alert: "飲食店が見つかりませんでした。" and return if @restaurant.nil?

    @my_review = @restaurant.reviews.find { |review| review.user_id == current_user.id }
    @last_visit = current_user.visit_histories.where(restaurant: @restaurant).order(visited_on: :desc).first
  end

  def visit_histories
    @visit_histories = current_user.visit_histories.includes(restaurant: :category).order(visited_on: :desc, id: :desc)
    @reviews_by_restaurant_id = current_user.reviews.index_by(&:restaurant_id)
  end

  def visit_history
    @visit_history = current_user.visit_histories.includes(:restaurant).find_by(id: params[:id])
    redirect_to visit_histories_path, alert: "訪問履歴が見つかりませんでした。" and return if @visit_history.nil?

    @review = current_user.reviews.find_by(restaurant_id: @visit_history.restaurant_id)
  end

  private

  # 検索条件フォーム（survey/_search_conditions）の値を、HotpepperClient.search に渡せる形にまとめる
  # 検索・個人のおすすめ・グループのおすすめで同じ条件を使う
  #   エリア（keyword）・ジャンル（複数）・価格帯・時間帯・こだわり（複数）・人数
  # 画面に無い値（一覧に無いジャンルコードなど）は無視する
  def search_conditions
    valid_genre_codes = Category.pluck(:code)
    valid_features = HotpepperClient::FEATURE_OPTIONS.map(&:last)
    valid_budgets = HotpepperClient::BUDGET_OPTIONS.map(&:last)
    valid_times = HotpepperClient::TIME_OPTIONS.map(&:last).compact_blank
    party_size = params[:party_size].to_i

    {
      keyword: params[:area].to_s.strip.presence,
      genre_codes: Array(params[:genre_codes]).compact_blank & valid_genre_codes,
      budget_code: params[:budget_code].presence_in(valid_budgets),
      features: Array(params[:features]).compact_blank & valid_features,
      time: params[:time].presence_in(valid_times),
      party_size: party_size.positive? ? party_size.clamp(1, HotpepperClient::MAX_PARTY_SIZE) : nil
    }
  end

  def location_given?(conditions)
    conditions[:keyword].present?
  end
end
