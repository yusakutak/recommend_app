require "test_helper"
require "minitest/mock"

# 個人のおすすめ：ジャンルの選び方と、こだわりアンケートによる並び替え（実際のAPIは呼ばない）
class RecommendScoreUserTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "solo@example.com", password: "password123", user_code: "solo_user")
    @izakaya = Category.create!(category: "居酒屋", code: "T001")
    @washoku = Category.create!(category: "和食", code: "T004")
    @ramen = Category.create!(category: "ラーメン", code: "T013")
    Preference.create!(user: @user, category: @izakaya, preference: 5) # 100%
    Preference.create!(user: @user, category: @washoku, preference: 4) # 80%
    Preference.create!(user: @user, category: @ramen, preference: 2)   # 40%（あまり好きではない）
  end

  def shop(name, category, **detail)
    Restaurant.create!(name: name, category: category, shop_id: name, detail_json: detail.to_json)
  end

  # HotPepperへの問い合わせを差し替えて、渡した条件と結果を返す
  def recommend(conditions = { keyword: "渋谷" }, shops: [])
    sent = nil
    result = HotpepperClient.stub(:import_and_search, ->(**args) { sent = args; shops }) do
      RecommendScore.recommend_for_user(@user, conditions)
    end
    [ result, sent ]
  end

  test "ジャンルは好み（マッチ率60%以上）から選び、条件で渡されたジャンルは使わない" do
    _result, sent = recommend({ keyword: "渋谷", genre_codes: [ "T013" ] })
    assert_equal [ "T001", "T004" ], sent[:genre_codes]
  end

  test "人数などの条件は、そのままHotPepperへの問い合わせに渡す" do
    _result, sent = recommend({ keyword: "渋谷", party_size: 10, features: [ "smoking" ] })
    assert_equal 10, sent[:party_size]
    assert_equal [ "smoking" ], sent[:features]
  end

  test "こだわりの回答が無ければ、マッチ率の高い順に並べ、印は付けない" do
    plain = shop("和食の店", @washoku, free_drink: "あり")
    best = shop("居酒屋の店", @izakaya, free_drink: "なし")
    result, _sent = recommend(shops: [ plain, best ])
    assert_equal [ best, plain ], result.map(&:first)
    assert_equal [ [], [] ], result.map(&:last)
  end

  test "希望したこだわりに当てはまる店は、上に出て印が付く（マッチ率そのものは変えない）" do
    FeaturePreference.create!(user: @user, feature: "free_drink", value: 1)
    FeaturePreference.create!(user: @user, feature: "free_food", value: 1)
    FeaturePreference.create!(user: @user, feature: "private_room", value: 1)
    # 和食（80%）でも、飲み放題・食べ放題・個室の3つが当てはまれば 80 + 10×3 = 110 相当で、居酒屋（100%）より上
    matched = shop("和食の店", @washoku, free_drink: "あり ：全コース飲み放題", free_food: "あり", private_room: "あり")
    plain = shop("居酒屋の店", @izakaya, free_drink: "なし", free_food: "なし ：一品ずつ", private_room: "なし")
    result, _sent = recommend(shops: [ plain, matched ])

    assert_equal [ matched, plain ], result.map(&:first)
    assert_equal 80, result.first[1] # 画面に出すマッチ率は80%のまま
    assert_equal [ "飲み放題あり", "食べ放題あり", "個室あり" ], result.first[3]
  end

  test "希望条件が1つ当てはまるだけでは、マッチ率が20%高い店は追い越さない" do
    FeaturePreference.create!(user: @user, feature: "free_drink", value: 1)
    matched = shop("和食の店", @washoku, free_drink: "あり")   # 80 + 10 = 90
    plain = shop("居酒屋の店", @izakaya, free_drink: "なし")   # 100
    result, _sent = recommend(shops: [ matched, plain ])
    assert_equal [ plain, matched ], result.map(&:first)
  end

  test "煙が苦手なら全面禁煙の店に印が付き、喫煙席が欲しいなら喫煙できる店に印が付く" do
    no_smoke = shop("禁煙の店", @izakaya, non_smoking: "全面禁煙")
    smoke = shop("喫煙できる店", @izakaya, non_smoking: "一部禁煙")

    FeaturePreference.create!(user: @user, feature: "smoking", value: -1)
    result, _sent = recommend(shops: [ smoke, no_smoke ])
    assert_equal [ "全面禁煙" ], result.find { |r, *_| r == no_smoke }.last
    assert_equal [], result.find { |r, *_| r == smoke }.last

    @user.feature_preferences.find_by(feature: "smoking").update!(value: 1)
    result, _sent = recommend(shops: [ smoke, no_smoke ])
    assert_equal [ "喫煙席あり" ], result.find { |r, *_| r == smoke }.last
  end
end
