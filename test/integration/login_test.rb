require "test_helper"

# ログインは「ユーザーID」「メールアドレス」のどちらでもできる
class LoginTest < ActionDispatch::IntegrationTest
  def setup
    @user = User.create!(email: "taro@example.jp", password: "password123", user_code: "Taro_123")
  end

  def log_in(login, password = "password123")
    post user_session_path, params: { user: { login: login, password: password } }
  end

  test "ログイン画面の入力欄はユーザーIDまたはメールアドレスの1つだけ" do
    get new_user_session_path
    assert_select "input[name='user[login]']"
    assert_select "input[name='user[email]']", 0
  end

  test "ユーザーIDでログインできる（大文字・小文字は区別しない）" do
    log_in "taro_123"
    assert_redirected_to mypage_path
  end

  test "メールアドレスでもログインできる" do
    log_in "TARO@example.jp"
    assert_redirected_to mypage_path
  end

  test "画面の表示どおり@を付けたユーザーIDでもログインできる" do
    log_in "@Taro_123"
    assert_redirected_to mypage_path
  end

  test "前後の空白は無視する" do
    log_in "  Taro_123  "
    assert_redirected_to mypage_path
  end

  test "パスワードが違えばログインできない" do
    log_in "Taro_123", "wrong-password"
    assert_response :unprocessable_entity
    assert_match "ユーザーID（またはメールアドレス）かパスワードが違います", response.body
  end

  test "存在しないユーザーIDではログインできない" do
    log_in "nobody_here"
    assert_response :unprocessable_entity
  end
end
