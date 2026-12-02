require "test_helper"

# フレンド申請の承認まわりの権限チェック
# フレンドになると相手の嗜好プロファイルが見られるので、勝手にフレンドになれないことを確認する
class FriendRequestSecurityTest < ActionDispatch::IntegrationTest
  def setup
    @requester = User.create!(email: "requester@example.com", password: "password123", user_code: "requester")
    @target = User.create!(email: "target@example.com", password: "password123", user_code: "target_user")
    @friend_request = Relationship.create!(follower: @requester, followed: @target, status: "pending")
  end

  test "申請した側は自分の申請を承認できない" do
    sign_in @requester
    patch accept_relationship_path(@friend_request)

    assert_response :not_found
    assert_equal "pending", @friend_request.reload.status
    assert_not @requester.friend_with?(@target)

    # フレンドではないので相手の嗜好プロファイルも見られない
    # （404応答ではセッションCookieが返らないので、ログインし直してから確認する）
    sign_in @requester
    get user_path(@target)
    assert_redirected_to friends_path
  end

  test "関係のない第三者は申請を承認できない" do
    outsider = User.create!(email: "outsider@example.com", password: "password123", user_code: "outsider")
    sign_in outsider
    patch accept_relationship_path(@friend_request)

    assert_response :not_found
    assert_equal "pending", @friend_request.reload.status
  end

  test "申請を受けた側は承認できる" do
    sign_in @target
    patch accept_relationship_path(@friend_request)

    assert_redirected_to friends_path
    assert_equal "accepted", @friend_request.reload.status
    assert @target.friend_with?(@requester)
  end
end
