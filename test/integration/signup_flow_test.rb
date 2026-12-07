require "test_helper"

# はじめての人：新規登録 → アンケート → マイページ
# 2回目以降：ログイン → マイページ
class SignupFlowTest < ActionDispatch::IntegrationTest
  test "新規登録の直後はアンケートへ進み、回答を保存するとマイページへ進む" do
    post user_registration_path, params: {
      user: { user_code: "new_user", email: "new@example.com", password: "password123", password_confirmation: "password123",
              research_consent: "1" }
    }
    assert_redirected_to form_path(welcome: 1)
    assert_not_nil User.find_by(user_code: "new_user").research_consented_at

    follow_redirect!
    assert_match "登録ありがとうございます", response.body
    assert_select "input[type=hidden][name=welcome]"

    category = categories(:one)
    patch form_path, params: { welcome: 1, preferences: { category.id => 4 } }
    assert_redirected_to mypage_path
    assert_equal 4, User.find_by(user_code: "new_user").preference_for(category).preference
  end

  test "2回目以降のログインはマイページへ進む" do
    User.create!(user_code: "returning", email: "returning@example.com", password: "password123")
    post user_session_path, params: { user: { login: "returning", password: "password123" } }
    assert_redirected_to mypage_path
  end

  test "アカウント編集でメールアドレスを変更できる（ユーザーIDは変えられない）" do
    user = User.create!(user_code: "editor", email: "before@example.com", password: "password123")
    sign_in user
    put user_registration_path, params: {
      user: { email: "after@example.com", user_code: "hacked", current_password: "password123" }
    }
    user.reload
    assert_equal "after@example.com", user.email
    assert_equal "editor", user.user_code
  end

  test "マイページから開いたアンケートは、保存後もアンケート画面のまま" do
    sign_in users(:one)
    get form_path
    assert_select "input[type=hidden][name=welcome]", 0

    patch form_path, params: { preferences: { categories(:two).id => 5 } }
    assert_redirected_to form_path
  end
end
