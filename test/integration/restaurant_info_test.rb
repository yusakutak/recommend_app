require "test_helper"
require "minitest/mock"

# 店の一覧のカードと詳しいページに、比べるための情報（予算・アクセス・飲み放題など）が出ることの確認
class RestaurantInfoTest < ActionDispatch::IntegrationTest
  def setup
    sign_in users(:one)
    @restaurant = Restaurant.create!(
      name: "テスト酒場", category: categories(:one), shop_id: "INFO001", address: "東京都新宿区1-1",
      detail_json: {
        budget: "2001～3000円", access: "JR新宿駅東口より徒歩3分",
        free_drink: "あり ：2時間飲み放題1500円", free_food: "なし", private_room: "あり"
      }.to_json
    )
  end

  test "検索結果のカードに予算・アクセス・飲み放題が出る" do
    HotpepperClient.stub(:import_and_search, ->(**) { [ @restaurant ] }) do
      get search_path, params: { area: "新宿" }
    end
    assert_response :success
    assert_match "予算目安 2001～3000円", response.body
    assert_match "JR新宿駅東口より徒歩3分", response.body
    assert_match "飲み放題：2時間飲み放題1500円", response.body
    assert_match %r{<span class="feature-tag">個室</span>}, response.body
    assert_no_match %r{<span class="feature-tag">食べ放題</span>}, response.body
    assert_match "飲み放題コースの料金ではありません", response.body
  end

  test "詳しいページに飲み放題・食べ放題の内容が出る" do
    get restaurant_path(@restaurant)
    assert_response :success
    assert_match "2時間飲み放題1500円", response.body
    assert_match "料金やコースの内容は、HOT PEPPERのページで確認してください", response.body
    assert_match "食べ放題", response.body
  end
end
