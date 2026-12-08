class Category < ApplicationRecord
  has_many :preferences
  has_many :users, through: :preferences
  has_many :restaurants

  validates :code, uniqueness: true, allow_nil: true

  # 名前だけではどんなお店か分かりにくいジャンルに、アンケートで添える例
  EXAMPLES = {
    "G003" => "例：創作和食、無国籍料理、和と洋を組み合わせた料理など、決まったジャンルにとらわれない料理",
    "G015" => "例：定食屋・食堂、丼もの、ファストフード、お弁当・テイクアウトなど、ほかのジャンルに当てはまらないお店"
  }.freeze

  # このジャンルの例（無ければnil）
  def examples
    EXAMPLES[code]
  end
end
