require "test_helper"

# 実験用：ログイン回数・利用した日の記録（研究協力の同意はGoogleフォームで取るため、アプリでは扱わない）
class UsageTrackingTest < ActionDispatch::IntegrationTest
  test "新規登録の画面に、研究協力の同意の欄は無い" do
    get new_user_registration_path
    assert_response :success
    assert_select "input[name='user[research_consent]']", 0
    assert_no_match "研究へのご協力のお願い", response.body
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
