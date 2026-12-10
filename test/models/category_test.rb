require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "17ジャンルすべてに例を添える" do
    codes = %w[G001 G002 G003 G004 G005 G006 G007 G008 G009 G010 G011 G012 G013 G014 G015 G016 G017]
    codes.each { |code| assert_match(/\A例：/, Category.new(code: code).examples, code) }
    assert_match "定食屋", Category.new(code: "G015").examples
    assert_match "寿司", Category.new(code: "G004").examples
  end

  test "知らないコードには例を出さない" do
    assert_nil Category.new(code: "X999").examples
  end
end
