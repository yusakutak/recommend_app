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
  end

  test "layout links as signed in user" do
    sign_in users(:one)
    get root_path
    assert_template "survey/home"
    # ヘッダー：ロゴ（マイページへ）・マイページ・ログアウトだけ。ホーム・アンケートは置かない
    assert_select "header a#logo[href=?]", mypage_path
    assert_select "header a[href=?]", mypage_path, 2
    assert_select "header form[action=?]", destroy_user_session_path
    assert_select "header a[href=?]", form_path, 0
    assert_select "header a[href=?]", root_path, 0
  end
end
