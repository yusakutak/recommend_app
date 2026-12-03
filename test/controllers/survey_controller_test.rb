require "test_helper"

class SurveyControllerTest < ActionDispatch::IntegrationTest
  def setup
    @base_title = "Recommend App"
  end

  test "should get root" do
    get root_path
    assert_response :success
    assert_select "title", "#{@base_title}"
  end


  test "should get form" do
    sign_in users(:one)
    get form_path
    assert_response :success
    assert_select "title", "#{@base_title}"
  end

  # エリア未指定ならHotPepperに問い合わせず、エリア指定を促す
  test "mypage asks for area before recommending" do
    sign_in users(:one)
    get mypage_path
    assert_response :success
    assert_select "input[name=area]"
    assert_select "input[name=party_size]"
    # おすすめではジャンルはアプリが好みから選ぶので、ジャンル欄は出さない
    assert_select "input[name='genre_codes[]']", 0
    assert_select "input[name='features[]']", HotpepperClient::FEATURE_OPTIONS.size
    # 位置情報は使わない（セキュリティ上の理由で除外）
    assert_no_match "現在地", response.body
    assert_select "input[name=lat]", 0
  end

  test "search, groups, and survey form pages render" do
    sign_in users(:one)
    get search_path
    assert_response :success
    assert_select "summary.toggle-button"
    # 検索画面も、おすすめと同じ条件フォーム（＋キーワード欄）。ジャンルは複数選択
    assert_select "input[name=keyword]"
    assert_select "input[name=area]"
    assert_select "input[name=party_size]"
    assert_select "input[type=checkbox][name='genre_codes[]']", Category.count
    assert_select "input[name=time]", HotpepperClient::TIME_OPTIONS.size
    assert_select "input[name='features[]']", HotpepperClient::FEATURE_OPTIONS.size
    get groups_path
    assert_response :success
    assert_select "summary.toggle-button", "グループを新規作成"
    get form_path
    assert_response :success
    assert_select "label.option-chip"
  end

  test "group page shows condition form" do
    user = users(:one)
    group = Group.create!(name: "テスト班")
    group.users << user
    sign_in user
    get group_path(group)
    assert_response :success
    assert_select "input[name=area]"
    assert_select "input[name=time]", 3
    # グループでも同じ条件フォーム（キーワード欄・ジャンル欄は検索画面だけ）
    assert_select "input[name='genre_codes[]']", 0
    assert_select "input[name=keyword]", 0
    # 最初に開いたときは、人数にメンバー数が入っている
    assert_select "input[name=party_size][value=?]", "1"

    # 人数欄を空にして送ったら、人数指定なし
    get group_path(group), params: { area: "", party_size: "" }
    assert_select "input[name=party_size]:not([value])"
  end

  test "survey form has feature questions and saves them" do
    user = users(:one)
    sign_in user
    get form_path
    assert_select "input[type=radio][name='feature_preferences[smoking]']", 3
    # 未回答は「どちらでもよい」が選ばれている
    assert_select "input[name='feature_preferences[free_drink]'][value='0'][checked]"

    patch form_path, params: { feature_preferences: { free_drink: "1", smoking: "-1", unknown: "1" } }
    assert_equal 1, user.feature_values["free_drink"]
    assert_equal(-1, user.feature_values["smoking"])
    assert_not user.feature_preferences.exists?(feature: "unknown")
  end
end
