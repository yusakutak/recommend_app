require "test_helper"
require "minitest/mock"

# グループのおすすめ R(G,c) = A_c − 0.5σ_c に、メンバーのレビューが反映されることの確認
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

  # 3人のメンバーが、あるジャンルにそれぞれ answers のように答えたときのスコア
  def score_for(answers)
    category = Category.create!(category: "比較用#{answers.join}", code: "C#{answers.join}")
    members = answers.each_with_index.map do |answer, i|
      user = User.create!(email: "m#{answers.join}#{i}@example.com", password: "password123", user_code: "m#{answers.join}#{i}")
      Preference.create!(user: user, category: category, preference: answer)
      user
    end
    RecommendScore.group_score_for_category(members, category)
  end

  test "レビューが無ければ、アンケートの回答だけで計算する" do
    # 平均4・ばらつき0 → 4 − 0.5×0 = 4.0
    assert_in_delta 4.0, group_score
  end

  test "全員が高評価したジャンルはスコアが上がる" do
    review!(@alice, 5, "S1")
    review!(@bob, 5, "S2")
    # 2人とも 4 + 0.5 = 4.5 → 4.5 − 0 = 4.5
    assert_in_delta 4.5, group_score
  end

  test "1人だけが低評価したジャンルはスコアが下がる" do
    review!(@bob, 1, "S1")
    # alice 4.0, bob 3.5 → 平均3.75, σ0.25 → 3.75 − 0.125 = 3.625
    assert_in_delta 3.625, group_score
  end

  test "1人だけ高評価なら少し上がる（全員が高評価したときほどは上がらない）" do
    review!(@alice, 5, "S1")
    # alice 4.5, bob 4.0 → 平均4.25, σ0.25 → 4.25 − 0.125 = 4.125
    assert_in_delta 4.125, group_score
  end

  test "全員が好きなジャンルは、全員がどちらでもないジャンルより上になる" do
    # 以前の式 A/(1+σ) では (3,3,3)=3.0 が (5,4,4)=2.95 より上になっていた
    indifferent = score_for([ 3, 3, 3 ])
    liked = score_for([ 5, 4, 4 ])
    assert_in_delta 3.0, indifferent
    assert_in_delta 4.10, liked, 0.01
    assert_operator liked, :>, indifferent
  end

  test "平均が同じなら、好みが割れているジャンルは下になる" do
    # (4,4,4) と (5,5,2) はどちらも平均4.0。後者は1人が我慢することになる
    assert_in_delta 4.0, score_for([ 4, 4, 4 ])
    assert_in_delta 3.29, score_for([ 5, 5, 2 ]), 0.01
  end

  test "アンケートで嫌い・アレルギー（1）のメンバーがいれば、レビューが良くても候補にしない" do
    @bob.preferences.find_by(category: @izakaya).update!(preference: 1)
    review!(@bob, 5, "S1")
    assert_nil group_score
  end
end
