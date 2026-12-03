# アンケートの「こだわり」（飲み放題・食べ放題・個室・たばこ）への回答
# value：1（あると嬉しい／喫煙席が欲しい）・0（どちらでもよい）・-1（いらない／煙は苦手）
class CreateFeaturePreferences < ActiveRecord::Migration[8.0]
  def change
    create_table :feature_preferences do |t|
      t.references :user, null: false, foreign_key: true
      t.string :feature, null: false
      t.integer :value, null: false, default: 0
      t.timestamps
    end
    add_index :feature_preferences, [ :user_id, :feature ], unique: true
  end
end
