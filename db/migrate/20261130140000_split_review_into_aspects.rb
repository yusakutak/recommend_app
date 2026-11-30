# レビューを「味・スピード・雰囲気」の3項目に分ける（各項目に★とコメント、どちらも任意）
# 総合評価(rating)は必須のまま。自由記述のcommentは3項目のコメントに置き換える
# 今後、項目別の評価を学習データとして使いやすくするため
class SplitReviewIntoAspects < ActiveRecord::Migration[8.0]
  def change
    add_column :reviews, :taste_rating, :integer
    add_column :reviews, :speed_rating, :integer
    add_column :reviews, :atmosphere_rating, :integer
    add_column :reviews, :taste_comment, :text
    add_column :reviews, :speed_comment, :text
    add_column :reviews, :atmosphere_comment, :text

    remove_column :reviews, :comment, :text
  end
end
