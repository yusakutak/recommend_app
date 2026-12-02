class RelationshipsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_relationship, only: [ :destroy ]

  def create
    code = params[:user_code].to_s.strip.delete_prefix("@")
    followed = User.where("LOWER(user_code) = ?", code.downcase).first

    if followed.nil?
      redirect_to friends_path, alert: "そのユーザーIDのユーザーが見つかりませんでした。" and return
    end

    if followed == current_user
      redirect_to friends_path, alert: "自分自身にはフレンド申請できません。" and return
    end

    reverse_request = current_user.passive_relationships.pending.find_by(follower_id: followed.id)

    if reverse_request
      reverse_request.update!(status: "accepted")
      redirect_to friends_path, notice: "@#{followed.user_code}さんとフレンドになりました。"
    else
      current_user.active_relationships.find_or_create_by!(followed_id: followed.id) do |relationship|
        relationship.status = "pending"
      end
      redirect_to friends_path, notice: "@#{followed.user_code}さんにフレンド申請を送りました。"
    end
  end

  def accept
    # 承認できるのは「自分宛に届いた承認待ちの申請」だけ
    # （申請した側が自分で承認して、勝手にフレンドになれないようにする）
    @relationship = current_user.passive_relationships.pending.find(params[:id])
    @relationship.update!(status: "accepted")
    redirect_to friends_path, notice: "フレンド申請を承認しました。"
  end

  def destroy
    @relationship.destroy
    redirect_to friends_path, notice: "フレンド関係を解除しました。"
  end

  private

  def set_relationship
    @relationship = Relationship.where(follower_id: current_user.id).or(Relationship.where(followed_id: current_user.id)).find(params[:id])
  end
end
