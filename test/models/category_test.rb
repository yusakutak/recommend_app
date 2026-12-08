require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "分かりにくいジャンルには例を添える" do
    assert_match "定食屋", Category.new(code: "G015").examples
    assert_match "無国籍料理", Category.new(code: "G003").examples
    assert_nil Category.new(code: "G001").examples
  end
end
