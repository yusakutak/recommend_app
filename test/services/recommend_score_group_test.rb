require "test_helper"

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

  test "ジャンルを選ぶと、そのジャンルだけで順位を付ける" do
    washoku = Category.create!(category: "和食", code: "T004")
    Preference.create!(user: @alice, category: washoku, preference: 3)
    Preference.create!(user: @bob, category: washoku, preference: 3)

    all = RecommendScore.recommend_for_group(@group).map(&:first)
    selected = RecommendScore.recommend_for_group(@group, genre_codes: [ "T004" ]).map(&:first)
    assert_equal [ @izakaya, washoku ], all
    assert_equal [ washoku ], selected
  end

  test "アンケートで嫌い・アレルギー（1）のメンバーがいれば、レビューが良くても候補にしない" do
    @bob.preferences.find_by(category: @izakaya).update!(preference: 1)
    review!(@bob, 5, "S1")
    assert_nil group_score
  end
end
