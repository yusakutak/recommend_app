require "test_helper"
require "minitest/mock"

# 個人のおすすめで、検索条件のジャンル選択がどう効くか（実際のAPIは呼ばない）
class RecommendScoreUserTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "solo@example.com", password: "password123", user_code: "solo_user")
    @izakaya = Category.create!(category: "居酒屋", code: "T001")
    @washoku = Category.create!(category: "和食", code: "T004")
    @ramen = Category.create!(category: "ラーメン", code: "T013")
    @cafe = Category.create!(category: "カフェ", code: "T014")
    Preference.create!(user: @user, category: @izakaya, preference: 5)
    Preference.create!(user: @user, category: @washoku, preference: 4)
    Preference.create!(user: @user, category: @ramen, preference: 2) # あまり好きではない（40%）
    Preference.create!(user: @user, category: @cafe, preference: 1)  # 嫌い・アレルギー
  end

  # HotPepperへの問い合わせを差し替えて、どのジャンルで探しに行ったかを返す
  def searched_genres(conditions)
    sent = nil
    HotpepperClient.stub(:import_and_search, ->(**args) { sent = args; [] }) do
      RecommendScore.recommend_for_user(@user, conditions)
    end
    sent && sent[:genre_codes]
  end

  test "ジャンルを選ばなければ、マッチ率60%以上の好きなジャンルから探す" do
    assert_equal [ "T001", "T004" ], searched_genres({ keyword: "渋谷", genre_codes: [] })
  end

  test "ジャンルを選べば、その中から探す（本人が選んだので60%未満でも探す）" do
    assert_equal [ "T013" ], searched_genres({ keyword: "渋谷", genre_codes: [ "T013" ] })
  end

  test "嫌い・アレルギーと答えたジャンルは、選んでも探さない" do
    assert_nil searched_genres({ keyword: "渋谷", genre_codes: [ "T014" ] })
  end

  test "人数などの条件は、そのままHotPepperへの問い合わせに渡す" do
    sent = nil
    HotpepperClient.stub(:import_and_search, ->(**args) { sent = args; [] }) do
      RecommendScore.recommend_for_user(@user, { keyword: "渋谷", genre_codes: [], party_size: 10, features: [ "smoking" ] })
    end
    assert_equal 10, sent[:party_size]
    assert_equal [ "smoking" ], sent[:features]
  end
end
