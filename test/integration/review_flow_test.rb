require "test_helper"

# 「この店に行った」→ レビュー投稿 → 本人のマッチ率が変わる、の一連の流れ
class ReviewFlowTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:one)
    @category = categories(:two)
    @preference = Preference.create!(user: @user, category: @category, preference: 4) # 80%
    @restaurant = Restaurant.create!(name: "テスト食堂", category: @category, shop_id: "TEST001")
    sign_in @user
  end

  test "visit, review, and the user's match rate changes by rating" do
    assert_difference "VisitHistory.count", 1 do
      post restaurant_visit_path(@restaurant)
    end
    visit = VisitHistory.last
    assert_redirected_to visit_history_path(visit)

    # 同じ日にもう一度押しても増えない
    assert_no_difference("VisitHistory.count") { post restaurant_visit_path(@restaurant) }

    # レビュー前は「レビュー待ち」に出る
    get mypage_path
    assert_match "レビュー待ちのお店", response.body

    assert_equal 80, RecommendScore.match_rate(@user, @restaurant)

    # ★5 → +10
    post visit_history_review_path(visit), params: { review: {
      rating: 5,
      taste_rating: 5, taste_comment: "おいしかった",
      speed_rating: "", speed_comment: "",
      atmosphere_rating: 3, atmosphere_comment: "少しにぎやか"
    } }
    assert_redirected_to visit_history_path(visit)
    assert_equal 90, RecommendScore.match_rate(@user, @restaurant)

    review = Review.last
    assert_equal [ 5, nil, 3 ], [ review.taste_rating, review.speed_rating, review.atmosphere_rating ]
    assert_equal [ "おいしかった", nil, "少しにぎやか" ], [ review.taste_comment, review.speed_comment, review.atmosphere_comment ]

    get visit_history_path(visit)
    assert_match "おいしかった", response.body
    assert_select "input[name='review[speed_rating]']", 6 # 未評価＋★1〜5

    # 同じ店は上書き（1人1店1件）。★3 → 変動なし
    assert_no_difference "Review.count" do
      post visit_history_review_path(visit), params: { review: { rating: 3 } }
    end
    assert_equal 80, RecommendScore.match_rate(@user, @restaurant)

    # ★1 → -10
    post visit_history_review_path(visit), params: { review: { rating: 1 } }
    assert_equal 70, RecommendScore.match_rate(@user, @restaurant)

    # 他のユーザーのマッチ率には影響しない
    users(:two).preferences.find_or_initialize_by(category: @category).update!(preference: 4)
    assert_equal 80, RecommendScore.match_rate(users(:two), @restaurant)

    # レビュー後はレビュー待ちから消える
    get mypage_path
    assert_no_match "レビュー待ちのお店", response.body
  end

  test "adjustment is capped at +-20 per genre" do
    3.times do |i|
      restaurant = Restaurant.create!(name: "店#{i}", category: @category, shop_id: "CAP#{i}")
      Review.create!(user: @user, restaurant: restaurant, rating: 5)
    end
    assert_equal 20, RecommendScore.review_adjustments(@user)[@category.id]
    assert_equal 100, RecommendScore.match_rate(@user, @restaurant)
  end

  test "review without rating is rejected" do
    post restaurant_visit_path(@restaurant)
    visit = VisitHistory.last
    assert_no_difference "Review.count" do
      post visit_history_review_path(visit), params: { review: { taste_comment: "★なし" } }
    end
    follow_redirect!
    assert_match "選んでください", response.body
  end

  test "cannot review another user's visit" do
    other_visit = VisitHistory.create!(user: users(:two), restaurant: @restaurant, visited_on: Date.current)
    post visit_history_review_path(other_visit), params: { review: { rating: 5 } }
    assert_redirected_to visit_histories_path
    assert_equal 0, Review.count
  end

  test "pages render" do
    post restaurant_visit_path(@restaurant)
    get restaurant_path(@restaurant)
    assert_response :success
    assert_match "この店に行った", response.body
    get visit_histories_path
    assert_response :success
    get visit_history_path(VisitHistory.last)
    assert_response :success
    assert_select "input[name='review[rating]']", 5
    get user_path(@user)
    assert_response :success
  end
end
