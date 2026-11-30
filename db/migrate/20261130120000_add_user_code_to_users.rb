# フレンド検索用のユーザーID（登録時に本人が決める・変更不可）
# 既存ユーザーには仮のID（user1, user2, ...）を自動で割り当てる
class AddUserCodeToUsers < ActiveRecord::Migration[8.0]
  def up
    add_column :users, :user_code, :string

    execute "UPDATE users SET user_code = 'user' || id WHERE user_code IS NULL"

    change_column_null :users, :user_code, false
    add_index :users, :user_code, unique: true
  end

  def down
    remove_index :users, :user_code
    remove_column :users, :user_code
  end
end
