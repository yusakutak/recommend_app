require "test_helper"
require "minitest/mock"

# グループのおすすめ R(G,c) = A_c / (1 + σ_c) に、メンバーのレビューが反映されることの確認
class RecommendScoreGroupTest < ActiveSupport::TestCase
  def setup
    @izakaya = Category.create!(category: "居酒屋", code: "T001")
    @alice = User.create!(email: "alice@example.com", password: "password123", user_code: "alice")
    @bob = User.create!(email: "bob@example.com", password: "password123", user_code: "bobby")
    @group = Group.create!(name: "テスト班")
    @group.users << [ @alice, @bob ]
    # 2人とも居酒屋は「まあ好き（4）」
    Preference.create!(user: @alice, category: @izakaya, preference: 4)
    Preference.create!(user: @bob, category: @izakaya, preference: 4)
  end

  def group_score
    RecommendScore.recommend_for_group(@group).to_h[@izakaya]
  end

  def review!(user, rating, shop_id)
    restaurant = Restaurant.create!(name: "店#{shop_id}", category: @izakaya, shop_id: shop_id)
    Review.create!(user: user, restaurant: restaurant, rating: rating)
  end

  test "レビューが無ければ、これまでどおりアンケートの回答だけで計算する" do
    # 平均4・ばらつき0 → 4 / (1 + 0) = 4.0
    assert_in_delta 4.0, group_score
  end

  test "全員が高評価したジャンルはスコアが上がる" do
    review!(@alice, 5, "S1")
    review!(@bob, 5, "S2")
    # 2人とも 4 + 0.5 = 4.5 → 4.5 / (1 + 0) = 4.5
    assert_in_delta 4.5, group_score
  end

  test "1人だけが低評価したジャンルはスコアが下がる" do
    review!(@bob, 1, "S1")
    # alice 4.0, bob 3.5 → 平均3.75, σ0.25 → 3.75 / 1.25 = 3.0
    assert_in_delta 3.0, group_score
  end

  test "1人だけ高評価でも、好みがばらつくのでスコアは少し下がる（合意しやすさを重視する式のため）" do
    review!(@alice, 5, "S1")
    # alice 4.5, bob 4.0 → 平均4.25, σ0.25 → 4.25 / 1.25 = 3.4
    assert_in_delta 3.4, group_score
  end

  test "こだわり：半数以上が「あると嬉しい」なら、その条件の店を上に出す" do
    FeaturePreference.create!(user: @alice, feature: "free_drink", value: 1)
    assert_equal [ :free_drink ], RecommendScore.wanted_features_for_group([ @alice, @bob ])

    third = User.create!(email: "carol@example.com", password: "password123", user_code: "carol")
    assert_equal [], RecommendScore.wanted_features_for_group([ @alice, @bob, third ]) # 3人中1人は半数未満
  end

  test "こだわり：1人でも煙が苦手なら、喫煙希望より全面禁煙を優先する" do
    FeaturePreference.create!(user: @alice, feature: "smoking", value: 1)
    FeaturePreference.create!(user: @bob, feature: "smoking", value: -1)
    assert_equal [ :non_smoking_all ], RecommendScore.wanted_features_for_group([ @alice, @bob ])
  end

  test "こだわりに当てはまる店は、同じジャンルの中で上に並び、印が付く" do
    FeaturePreference.create!(user: @alice, feature: "private_room", value: 1)
    FeaturePreference.create!(user: @bob, feature: "private_room", value: 1)
    plain = Restaurant.create!(name: "普通の店", category: @izakaya, shop_id: "P1", detail_json: { private_room: "なし" }.to_json)
    room = Restaurant.create!(name: "個室の店", category: @izakaya, shop_id: "P2", detail_json: { private_room: "あり" }.to_json)

    result = HotpepperClient.stub(:import_and_search, ->(**_args) { [ plain, room ] }) do
      RecommendScore.recommend_restaurants_for_group(@group, { keyword: "渋谷" })
    end
    assert_equal [ room, plain ], result.map(&:first)
    assert_in_delta 4.0, result.first[1] # グループスコアそのものは変えない
    assert_equal [ "個室あり" ], result.first[2]
  end

  test "アンケートで嫌い・アレルギー（1）のメンバーがいれば、レビューが良くても候補にしない" do
    @bob.preferences.find_by(category: @izakaya).update!(preference: 1)
    review!(@bob, 5, "S1")
    assert_nil group_score
  end
end
