require "test_helper"
require "minitest/mock"

# パスワード再設定（「パスワードを忘れた方」）
class PasswordResetTest < ActionDispatch::IntegrationTest
  def setup
    ActionMailer::Base.deliveries.clear
    @user = User.create!(email: "forgot@example.com", password: "password123", user_code: "forgot_user")
  end

  test "再設定の画面は日本語で表示される" do
    get new_user_password_path
    assert_response :success
    assert_select "h1", "パスワードの再設定"
  end

  test "登録済みのメールアドレスなら、再設定用のリンクを日本語のメールで送る" do
    post user_password_path, params: { user: { email: "forgot@example.com" } }
    assert_redirected_to new_user_session_path

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "forgot@example.com" ], mail.to
    assert_match "パスワード再設定", mail.subject
    assert_match "/users/password/edit?reset_password_token=", mail.body.to_s
  end

  test "登録されていないメールアドレスでも、登録の有無が分からない同じ案内を出す（メールは送らない）" do
    post user_password_path, params: { user: { email: "nobody@example.com" } }
    assert_redirected_to new_user_session_path
    assert_empty ActionMailer::Base.deliveries
  end

  test "メールの送信に失敗しても500エラーにせず、案内を出す" do
    User.stub(:send_reset_password_instructions, ->(*) { raise Errno::ECONNREFUSED }) do
      post user_password_path, params: { user: { email: "forgot@example.com" } }
    end
    assert_redirected_to new_user_password_path
    follow_redirect!
    assert_match "メールを送信できませんでした", response.body
  end

  test "メールのリンクから新しいパスワードを設定できる" do
    token = @user.send_reset_password_instructions
    put user_password_path, params: {
      user: { reset_password_token: token, password: "newpassword456", password_confirmation: "newpassword456" }
    }
    assert @user.reload.valid_password?("newpassword456")
  end
end
