# こだわりアンケート（飲み放題・食べ放題・個室・たばこ）は使わないことにしたので、テーブルを削除する
# 理由：こだわりは使う場面（昼・夜、1人・大人数など）によって変わるため、アンケートで固定すると
#       「昼に探しているのに飲み放題・喫煙可の店が上に出る」ことになる。その都度、検索条件のこだわり欄で選ぶ
class DropFeaturePreferences < ActiveRecord::Migration[8.0]
  def change
    drop_table :feature_preferences do |t|
      t.references :user, null: false, foreign_key: true
      t.string :feature, null: false
      t.integer :value, null: false, default: 0
      t.timestamps
      t.index [ :user_id, :feature ], unique: true
    end
  end
end
