# 実験の分析用：ログイン回数・日時（Devise trackable。IPアドレスは記録しない）、
# 研究協力への同意日時、利用した日（1日1行）を記録する
class AddTrackingAndConsentToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :sign_in_count, :integer, default: 0, null: false
    add_column :users, :current_sign_in_at, :datetime
    add_column :users, :last_sign_in_at, :datetime
    add_column :users, :research_consented_at, :datetime

    create_table :user_activities do |t|
      t.references :user, null: false, foreign_key: true
      t.date :used_on, null: false
      t.timestamps
    end
    add_index :user_activities, [ :user_id, :used_on ], unique: true
  end
end
