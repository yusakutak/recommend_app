# 「この店に行った」の記録（位置情報は使わず、ユーザー自身の申告で記録する）
class VisitHistoriesController < ApplicationController
  before_action :authenticate_user!

  def create
    restaurant = Restaurant.find_by(id: params[:restaurant_id])
    redirect_to search_path, alert: "飲食店が見つかりませんでした。" and return if restaurant.nil?

    # 同じ日に同じ店を2回押しても、訪問履歴は1件だけにする
    visit = current_user.visit_histories.find_or_create_by!(restaurant: restaurant, visited_on: Date.current)

    redirect_to visit_history_path(visit, **{ back: back_path }.compact), notice: "#{restaurant.name}の訪問を記録しました。レビューを書いてみましょう。"
  end
end
