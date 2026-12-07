require "test_helper"
require "minitest/mock"

# 個人のおすすめ：ジャンルの選び方と並び順（実際のAPIは呼ばない）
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

  def shop(name, category, address: "東京都渋谷区道玄坂1-1", **detail)
    Restaurant.create!(name: name, category: category, shop_id: name, address: address, detail_json: detail.to_json)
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

  test "マッチ率の高い順に並べる（マッチ率とレビュー補正も返す）" do
    washoku_shop = shop("和食の店", @washoku)
    izakaya_shop = shop("居酒屋の店", @izakaya)
    result, _sent = recommend(shops: [ washoku_shop, izakaya_shop ])
    assert_equal [ [ izakaya_shop, 100, 0 ], [ washoku_shop, 80, 0 ] ], result
  end

  test "説明文に地名が出てくるだけの、指定エリア外の店は除く" do
    # 実際に「吉祥寺」で目黒区の店が出てきた例を再現
    inside = shop("吉祥寺の店", @izakaya, address: "東京都武蔵野市吉祥寺本町1-1")
    near = shop("御殿山の店", @izakaya, address: "東京都武蔵野市御殿山1-2-1", access: "JR吉祥寺駅南口徒歩3分")
    outside = shop("自由が丘の店", @izakaya, address: "東京都目黒区自由が丘1-12-6", catch: "吉祥寺で人気の味")
    result, _sent = recommend({ keyword: "吉祥寺" }, shops: [ inside, near, outside ])
    assert_equal [ inside, near ].sort_by(&:id), result.map(&:first).sort_by(&:id)
  end
end
