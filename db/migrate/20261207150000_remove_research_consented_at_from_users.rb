# 研究協力の同意はGoogleフォーム（事前アンケート）で取ることにしたため、アプリでは記録しない
class RemoveResearchConsentedAtFromUsers < ActiveRecord::Migration[8.0]
  def change
    remove_column :users, :research_consented_at, :datetime
  end
end
