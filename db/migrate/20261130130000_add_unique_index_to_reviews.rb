# レビューは1人1店につき1件（再訪したら更新する）
class AddUniqueIndexToReviews < ActiveRecord::Migration[8.0]
  def change
    add_index :reviews, [ :user_id, :restaurant_id ], unique: true
  end
end
