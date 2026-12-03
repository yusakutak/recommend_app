require "test_helper"

class SiteLayoutTest < ActionDispatch::IntegrationTest
  test "layout links as guest" do
    get root_path
    assert_template "survey/home"
    # ヘッダー：ロゴ（トップページへ）とログインだけ
    assert_select "header a#logo[href=?]", root_path
    assert_select "header a[href=?]", new_user_session_path
    assert_select "header a[href=?]", form_path, 0
    assert_select "a[href=?]", new_user_registration_path
    # トップページ本文に、新規登録とログインのボタンが同じ大きさで並ぶ
    assert_select ".jumbotron a.btn.btn-lg[href=?]", new_user_registration_path
    assert_select ".jumbotron a.btn.btn-lg[href=?]", new_user_session_path
    # トップページはアプリの説明ページ（仕組み3ステップ・機能一覧6つ）
    assert_select ".about-steps li", 3
    assert_select ".about-feature", 6
    # 全ページ共通のフッターに、HotPepperのクレジットを表示する
    assert_select "footer.site-footer a[href=?]", "https://webservice.recruit.co.jp/"
  end

  test "mypage links to the about page" do
    sign_in users(:one)
    get mypage_path
    assert_select "a[href=?]", root_path, text: "このアプリの使い方・おすすめの仕組み"
  end

  test "layout links as signed in user" do
    sign_in users(:one)
    get root_path
    assert_template "survey/home"
    # ヘッダー：ロゴ（マイページへ）・使い方（トップページの説明へ）・マイページ・ログアウトだけ。アンケートは置かない
    assert_select "header a#logo[href=?]", mypage_path
    assert_select "header a[href=?]", root_path, text: "使い方"
    assert_select "header a[href=?]", mypage_path, 2
    assert_select "header form[action=?]", destroy_user_session_path
    assert_select "header a[href=?]", form_path, 0
  end
end
