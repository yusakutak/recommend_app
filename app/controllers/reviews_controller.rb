# レビュー（★1〜5とコメント）の投稿・更新
# 1人1店につき1件。すでにレビューがあれば上書きする
# 投稿したレビューは RecommendScore.review_adjustments で、その本人の今後のおすすめ（個人・所属グループ）に反映される
class ReviewsController < ApplicationController
  before_action :authenticate_user!

  def create
    visit = current_user.visit_histories.find_by(id: params[:visit_history_id])
    redirect_to visit_histories_path, alert: "訪問履歴が見つかりませんでした。" and return if visit.nil?

    review = current_user.reviews.find_or_initialize_by(restaurant_id: visit.restaurant_id)
    review.rating = params.dig(:review, :rating)
    Review::ASPECTS.each_key do |aspect|
      # 項目別の★は任意（未選択なら空文字が来るのでnilにする）
      review.public_send(:"#{aspect}_rating=", params.dig(:review, :"#{aspect}_rating").presence)
      review.public_send(:"#{aspect}_comment=", params.dig(:review, :"#{aspect}_comment").to_s.strip.presence)
    end

    # 店のページを開く前の画面（グループなど）に戻れるよう、戻り先を引き継ぐ
    back = { back: back_path }.compact
    if review.save
      redirect_to visit_history_path(visit, **back), notice: "レビューを保存しました。今後のおすすめに反映されます。"
    else
      redirect_to visit_history_path(visit, **back), alert: review.errors.full_messages.join(" / ")
    end
  end
end
