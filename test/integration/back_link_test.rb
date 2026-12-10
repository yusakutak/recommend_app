require "test_helper"

# 店のページ → 訪問の記録 → レビュー のあとも、店を開く前の画面（グループなど）に戻れる
class BackLinkTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:one)
    @restaurant = Restaurant.create!(name: "テスト食堂", category: categories(:two), shop_id: "TEST001")
    sign_in @user
  end

  test "group page path is carried through restaurant, visit and review" do
    back = "/groups/1?keyword=%E6%B8%8B%E8%B0%B7&party_size=4"

    get restaurant_path(@restaurant, back: back)
    assert_select "a[href=?]", back, text: "← グループのおすすめへ", count: 2 # 上のリンクと下のボタン
    assert_select "a.back-button[href=?]", back
    assert_select "form[action=?] input[name=back][value=?]", restaurant_visit_path(@restaurant), back

    post restaurant_visit_path(@restaurant), params: { back: back }
    visit = VisitHistory.last
    assert_redirected_to visit_history_path(visit, back: back)

    get visit_history_path(visit, back: back)
    assert_select "a[href=?]", back, text: "← グループのおすすめへ", count: 2
    assert_select "a.back-button[href=?]", back
    assert_select "input[type=hidden][name=back][value=?]", back

    post visit_history_review_path(visit), params: { back: back, review: { rating: 4 } }
    assert_redirected_to visit_history_path(visit, back: back)
  end

  test "labels follow where the user came from" do
    get restaurant_path(@restaurant, back: "/mypage")
    assert_select "a[href='/mypage']", text: "← マイページへ"

    get restaurant_path(@restaurant, back: "/search?keyword=x")
    assert_select "a[href='/search?keyword=x']", text: "← 検索結果へ"
  end

  test "without back, the restaurant page links to search and the visit page has no extra link" do
    get restaurant_path(@restaurant)
    assert_select "a[href=?]", search_path, text: "← 検索結果へ"
    assert_select "a.back-button", 0

    post restaurant_visit_path(@restaurant)
    visit = VisitHistory.last
    assert_redirected_to visit_history_path(visit)
    follow_redirect!
    assert_select "input[name=back]", 0
  end

  test "outside URLs are not used as the back link" do
    [ "https://evil.example/", "//evil.example/", "/\\evil.example", "javascript:alert(1)" ].each do |bad|
      get restaurant_path(@restaurant, back: bad)
      assert_select "a[href=?]", search_path, text: "← 検索結果へ"
      assert_select "a[href=?]", bad, 0
    end
  end
end
