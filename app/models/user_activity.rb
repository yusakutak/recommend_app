# ユーザーがアプリを使った日（日本時間で1日1行）。実験で「何日使ったか」を分析するために記録する
# ログイン状態を保持（remember me）していると再ログインしないため、ログイン回数だけでは利用頻度が分からない
class UserActivity < ApplicationRecord
  TIME_ZONE = "Asia/Tokyo".freeze

  belongs_to :user

  def self.today
    Time.find_zone(TIME_ZONE).today
  end

  # 今日の分がまだ無ければ記録する（同時アクセスで重複しても一意制約で1行に保たれる）
  def self.record!(user)
    insert_all([ { user_id: user.id, used_on: today, created_at: Time.current, updated_at: Time.current } ],
               unique_by: %i[user_id used_on])
  end
end
