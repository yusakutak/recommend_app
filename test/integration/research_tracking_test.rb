require "test_helper"

# 実験用：研究協力の同意（登録時に必須）と、ログイン回数・利用した日の記録
class ResearchTrackingTest < ActionDispatch::IntegrationTest
  def sign_up(consent)
    post user_registration_path, params: {
      user: { user_code: "consent_user", email: "consent@example.com", password: "password123",
              password_confirmation: "password123", research_consent: consent }
    }
  end

  test "研究へのご協力のお願いは、ログインしていなくても読める" do
    get research_path
    assert_response :success
    assert_match "研究へのご協力のお願い", response.body
  end

  test "新規登録の画面に、同意のチェックと説明ページへのリンクがある" do
    get new_user_registration_path
    assert_select "input[type=checkbox][name='user[research_consent]']"
    assert_select "a[href='#{research_path}']"
  end

  test "同意にチェックしないと登録できない" do
    assert_no_difference "User.count" do
      sign_up("0")
    end
    assert_response :unprocessable_entity
    assert_match "同意", response.body
  end

  test "同意のパラメータが無い登録も受け付けない" do
    assert_no_difference "User.count" do
      post user_registration_path, params: {
        user: { user_code: "no_param", email: "noparam@example.com", password: "password123", password_confirmation: "password123" }
      }
    end
  end

  test "ログインするたびに回数と日時を記録する（IPアドレスは記録しない）" do
    user = User.create!(user_code: "tracked", email: "tracked@example.com", password: "password123")
    2.times do
      post user_session_path, params: { user: { login: "tracked", password: "password123" } }
      delete destroy_user_session_path
    end
    user.reload
    assert_equal 2, user.sign_in_count
    assert_not_nil user.current_sign_in_at
    assert_not_nil user.last_sign_in_at
    assert_not User.column_names.include?("current_sign_in_ip")
  end

  test "アプリを使った日は、何回開いても1日1行だけ記録する" do
    user = users(:one)
    sign_in user
    assert_difference -> { user.user_activities.count }, 1 do
      get mypage_path
      get form_path
    end
    assert_equal UserActivity.today, user.user_activities.last.used_on
  end
end
