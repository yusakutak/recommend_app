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

  test "λ は 2〜4人なら0.5、5人以上は人数に応じて小さくなる" do
    [ 2, 3, 4 ].each { |n| assert_in_delta 0.5, RecommendScore.group_stddev_weight(n) }
    assert_in_delta 0.45, RecommendScore.group_stddev_weight(5)
    assert_in_delta 0.9 / Math.sqrt(5), RecommendScore.group_stddev_weight(6)
    assert_in_delta 0.30, RecommendScore.group_stddev_weight(10)
  end

  test "6人で1人だけ好みが上がっても、順位は下がらない" do
    # λ を0.5のままにすると (5,2,2,2,2,2) が (4,2,2,2,2,2) より下になっていた
    up = RecommendScore.group_score_from_scores([ 5, 2, 2, 2, 2, 2 ])
    before = RecommendScore.group_score_from_scores([ 4, 2, 2, 2, 2, 2 ])
    assert_operator up, :>, before
  end

  test "2〜8人のすべての点数の組み合わせで、誰も下がっていないジャンルは必ず上になる" do
    (2..8).each do |n|
      combos = [ 2, 3, 4, 5 ].repeated_combination(n).map { |c| c.sort.reverse }
      scores = combos.to_h { |c| [ c, RecommendScore.group_score_from_scores(c) ] }
      combos.each do |a|
        combos.each do |b|
          next if a == b || !a.zip(b).all? { |x, y| x >= y }
          assert_operator scores[a], :>, scores[b], "#{n}人: #{a} が #{b} より下になった"
        end
      end
    end
  end

  test "アンケートで嫌い・アレルギー（1）のメンバーがいれば、レビューが良くても候補にしない" do
    @bob.preferences.find_by(category: @izakaya).update!(preference: 1)
    review!(@bob, 5, "S1")
    assert_nil group_score
  end

  # ---- 表示の順番（同点のジャンルは交互に並べる） ----
  Shop = Struct.new(:name, :category_id)

  def order_of(results)
    RecommendScore.interleave_tied_genres(results).map { |shop, _score| shop.name }
  end

  test "同点のジャンルは1件ずつ交互に並べる" do
    # 居酒屋(5,5,4,3)・イタリアン(3,4,5,5)・フレンチ(4,5,3,5) はどれも 3.84 で同点
    results = [
      [ Shop.new("居1", 1), 3.835 ], [ Shop.new("居2", 1), 3.835 ],
      [ Shop.new("伊1", 2), 3.835 ], [ Shop.new("伊2", 2), 3.835 ],
      [ Shop.new("仏1", 3), 3.835 ]
    ]
    assert_equal %w[居1 伊1 仏1 居2 伊2], order_of(results)
  end

  test "点数に差があれば、高いジャンルを先にまとめて出す" do
    results = [
      [ Shop.new("低1", 1), 3.5 ], [ Shop.new("低2", 1), 3.5 ],
      [ Shop.new("高1", 2), 4.2 ], [ Shop.new("高2", 2), 4.2 ]
    ]
    assert_equal %w[高1 高2 低1 低2], order_of(results)
  end

  test "同点の2ジャンルを交互に出し切ってから、点数の低いジャンルを出す" do
    results = [
      [ Shop.new("A1", 1), 3.835 ], [ Shop.new("A2", 1), 3.835 ],
      [ Shop.new("B1", 2), 3.8350000001 ], [ Shop.new("B2", 2), 3.8350000001 ],
      [ Shop.new("C1", 3), 3.5 ]
    ]
    assert_equal %w[A1 B1 A2 B2 C1], order_of(results)
  end
end
