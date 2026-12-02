# 登録時の「名前」は使わなくなった（表示はユーザーIDに統一）ので、不要な個人情報として列ごと削除する
class RemoveNameFromUsers < ActiveRecord::Migration[8.0]
  def change
    remove_column :users, :name, :string, default: "", null: false
  end
end
